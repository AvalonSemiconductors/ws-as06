.. _vga:

VGA Demos
=========

Multiple VGA demos to once again attempt to use my DAC layouts for video output. The following demos are implemented at the given project IDs:

``'b01000``: 24-bit color demo by myself.

``'b01011``: `"The Drop" <https://github.com/rejunity/tt08-vga-drop>`__.

``'b01100``: `Underflow Cubed <https://github.com/toivoh/tt26-demo-4tile>`__.

``'b01101``: `A demo from algofoogle’s VGA experiments <https://github.com/algofoogle/ttsky25b-analog-vga-dacs>`__.

``'b01110``: `Wafer.space Logo Screen Saver (VGA) <https://github.com/TinyTapeout/tt-waferspace-vga-screensaver>`__.

---------------
Pad Assignments
---------------

All demos use the DACs for video color data and audio outputs and a TinyTapeout-style top-module template. These digital ports are forwarded as follows:

.. list-table:: Pad description
    :name: vga-pad-description
    :header-rows: 1
    
    * - Pad
      - TinyTapeout name
      - Type
    * - ``bidir[0]``
      - ``RSTn``
      - I (PD)
    * - ``bidir[8:1]``
      - ``ui_in[7:0]``
      - I (PU)
    * - ``bidir[16:9]``
      - ``uo_out[7:0]``
      - O
    * - ``bidir[24:17]``
      - ``uio_in[7:0]``, ``uio_out[7:0]``, ``uio_oe[7:0]``
      - IO (PU on inputs)

How these are used is up to the individual design. However, the VGA horizontal sync signal is always on ``uo_out[7]``/``bidir[8]`` and the VGA vertical sync signal is always on ``uo_out[3]``/``bidir[4]``. The 24-bit color demo as ``'b01000`` uses none of the other digital IOs.

Analog outputs are allocated as follows:

.. list-table:: Analog pad description
    :name: vga-analog-pad-description
    :header-rows: 1
    
    * - Pad
      - Usage
    * - ``analog[0]``
      - Audio out (if applicable)
    * - ``analog[1]``
      - VGA Red color channel
    * - ``analog[2]``
      - VGA Green color channel
    * - ``analog[3]``
      - VGA Blue color channel
