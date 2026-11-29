// AT24C256: 256-Kbit (32768 x 8) serial EEPROM, I2C address 0x50.
//
// A write transaction carries a 16-bit memory address (high byte first) and
// then data. Per the datasheet, writes roll over within the 64-byte page;
// sequential reads roll over the entire array. Erased cells read 0xFF.
//
// Write cycle: the STOP that ends a transaction which wrote data starts the
// internal write cycle (t_WR, 5 ms max). Until it completes the chip does not
// acknowledge its address, so firmware must wait or poll for the ACK before
// the next access. t_WR is modelled as 40000 CPU cycles (5 ms at 8 MHz).
fn meta() { #{ name: "AT24C256 EEPROM 0x50", bus: "i2c", address: 0x50 } }

fn init() {
    let m = blob();
    m.pad(32768, 0xFF);
    #{ ptr: 0, mem: m, need: 0, wrote: false, busy: 0 }
}

fn i2c_address(addr, read) {
    if addr != 0x50 || this.busy > 0 {
        return false;                  // absent, or busy with a write cycle
    }
    if !read {
        this.need = 2;                 // the two address bytes come first
        this.ptr = 0;
    }
    true
}

fn i2c_write(byte) {
    if this.need > 0 {
        this.ptr = ((this.ptr << 8) | byte) & 0x7FFF;
        this.need -= 1;
    } else {
        this.mem[this.ptr] = byte;
        this.wrote = true;
        let page = this.ptr - (this.ptr % 64);
        this.ptr = page + ((this.ptr + 1) % 64);
    }
    true
}

fn i2c_read(last) {
    let v = this.mem[this.ptr];
    this.ptr = (this.ptr + 1) % 32768; // sequential read rolls over the array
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
