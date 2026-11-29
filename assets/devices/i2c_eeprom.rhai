// 24C02-style serial EEPROM: 256 x 8, I2C address 0x50, 8-bit word address.
//
// A write transaction carries the word address and then data; the address
// auto-increments. Reads return mem[address++]. This single-pointer register
// shape is the template for most small I2C memories and sensors.
//
// Write cycle: the STOP that ends a transaction which wrote data starts the
// internal write cycle (t_WR, 5 ms max), during which the chip NACKs its
// address. t_WR is modelled as 40000 CPU cycles (5 ms at 8 MHz).
fn meta() { #{ name: "I2C EEPROM 0x50", bus: "i2c", address: 0x50 } }

fn init() {
    let m = blob();
    m.pad(256, 0xFF);                  // erased cells read 0xFF
    #{ ptr: 0, mem: m, first: true, wrote: false, busy: 0 }
}

fn i2c_address(addr, read) {
    if addr != 0x50 || this.busy > 0 {
        return false;                  // absent, or busy with a write cycle
    }
    this.first = true;                 // a write starts with the word address
    true
}

fn i2c_write(byte) {
    if this.first {
        this.ptr = byte;
        this.first = false;
    } else {
        this.mem[this.ptr] = byte;
        this.wrote = true;
        this.ptr = (this.ptr + 1) % 256;
    }
    true
}

fn i2c_read(last) {
    let v = this.mem[this.ptr];
    this.ptr = (this.ptr + 1) % 256;
    v
}

fn i2c_stop() {
    if this.wrote {
        this.wrote = false;
        this.busy = 40000;             // t_WR
    }
}

fn tick(cycles) {
    if this.busy > 0 {
        this.busy = if cycles >= this.busy { 0 } else { this.busy - cycles };
    }
}
