.. _usb:

USB CDC Test
============

Cloned from the TinyTapeout project `USB CDC (Serial) for Tiny Tapeout <https://github.com/urish/tt-usbcdc-device>`__, with added slew rate option on the USB data lines.

.. list-table:: Pad description
    :name: usb-pad-description
    :header-rows: 1

    * - Pad
      - Name
      - Type
      - Summary
    * - ``bidir[0]``
      - ``RSTn``
      - I (PU)
      - Active-low reset input
    * - ``bidir[1]``
      - ``demo_mode``
      - I
      - In demo mode, the device sends "Tiny Tapeout!" over USB once per second (RX in is ignored)
    * - ``bidir[1]``
      - ``demo_mode``
      - I (PD)
      - In demo mode, the device sends "Tiny Tapeout!" over USB once per second (RX in is ignored)
    * - ``bidir[4]``
      - ``RX``
      - I (PU)
      - UART Receive data input
    * - ``bidir[17]``
      - ``usb_p``
      - IO
      - USB positive data line (68 ohm series resistor recommended)
    * - ``bidir[18]``
      - ``usb_n``
      - IO
      - USB negative data line (68 ohm series resistor recommended)
    * - ``bidir[19]``
      - ``dp_pu_o``
      - IO
      - USB positive data pull-up enable, connected through 1.5k resistor to ``usb_p``
    * - ``bidir[21]``
      - ``TX``
      - O
      - UART Transmit data output
    * - ``bidir[24]``
      - ``configured``
      - O
      - Goes high once USB configuration is complete
    * - ``bidir[25]``
      - ``sl_p``
      - I (PD)
      - Reduces slew rate of ``usb_p`` when high
    * - ``bidir[26]``
      - ``sl_n``
      - I (PD)
      - Reduces slew rate of ``usb_n`` when high
