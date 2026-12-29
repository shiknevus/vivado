# U42 and CN25 via J1/J2, Schematic9 p.1. CLG484 compatible net labels,
# not a declaration of the installed silicon or the oscillator. 3V3 domain.
create_clock -period 5.000 -name sample200 [get_ports clk_200]
set_property -dict {PACKAGE_PIN E19 IOSTANDARD LVCMOS33} [get_ports spi_miso]
set_property -dict {PACKAGE_PIN F19 IOSTANDARD LVCMOS33} [get_ports spi_sclk]
set_property -dict {PACKAGE_PIN C18 IOSTANDARD LVCMOS33} [get_ports spi_cs_n]
set_property -dict {PACKAGE_PIN G17 IOSTANDARD LVCMOS33} [get_ports spi_pden]
set_property -dict {PACKAGE_PIN F18 IOSTANDARD LVCMOS33} [get_ports spi_ch_sel]
set_property -dict {PACKAGE_PIN AA19 IOSTANDARD LVCMOS33} [get_ports fiber_tx]
# ADS7945 16-clock interface. SCLK rises at 15 ns and falls at 25 ns.
# CS rises at 415 ns and falls at 500 ns. See SBAS539B, Table 1, 3 V.
# Forwarded SCLK is gated after edge 16. Its continued ideal waveform is
# conservative since there is no MISO capture in the idle part of the frame.
create_generated_clock -name ads_sclk -source [get_ports clk_200] -edges {7 11 17} [get_ports spi_sclk]
create_generated_clock -name ads_cs -source [get_ports clk_200] -edges {167 201 367} [get_ports spi_cs_n]
# SCLK-to-SDO max 9 ns / min 3 ns, CS-to-MSB max 12.5 ns.
# Provisional aggregate external path allowance 0..1 ns. Re-measure with
# the real carrier, connector, load and VCCO before any hardware release.
set_input_delay -clock ads_sclk -clock_fall -max 10.000 [get_ports spi_miso]
set_input_delay -clock ads_sclk -clock_fall -min 3.000 [get_ports spi_miso]
set_input_delay -clock ads_cs -clock_fall -add_delay -max 13.500 [get_ports spi_miso]
set_input_delay -clock ads_cs -clock_fall -add_delay -min 0.000 [get_ports spi_miso]
# Only this data input has a five-cycle sampling enable. First capture t=25
# ns after CS low, then 25 ns after each preceding SCLK falling edge.
set_multicycle_path 5 -setup -end -from [get_ports spi_miso] -to [get_pins -hier -filter {NAME =~ *u_adc/sr_reg*/D}]
set_multicycle_path 4 -hold -end -from [get_ports spi_miso] -to [get_pins -hier -filter {NAME =~ *u_adc/sr_reg*/D}]
