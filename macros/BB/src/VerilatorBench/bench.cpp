#include "Vtb.h"
#include "verilated.h"
#include <iostream>

static Vtb top;

double sc_time_stamp() { return 0; }

void halfclk() {
	top.clk_i = !top.clk_i;
	Verilated::timeInc(250000);
	top.eval();
}

int main(int argc, char** argv, char** env) {
#ifdef TRACE_ON
	std::cout << "Warning: tracing is ON!" << std::endl;
	Verilated::traceEverOn(true);
#endif
	top.rst_n = 0;
	top.clk_i = 0;
	halfclk();
	halfclk();
	halfclk();
	halfclk();
	halfclk();
	halfclk();
	halfclk();
	halfclk();
	halfclk();
	halfclk();
	halfclk();
	halfclk();
	halfclk();
	halfclk();
	halfclk();
	halfclk();
	halfclk();
	halfclk();
	halfclk();
	halfclk();
	halfclk();
	halfclk();
	halfclk();
	halfclk();
	top.rst_n = 1;
	
	for(int i = 0; i < 47176880*3+8192; i++) {
		halfclk();
		halfclk();
	}
	
	top.final();
	return 0;
}
