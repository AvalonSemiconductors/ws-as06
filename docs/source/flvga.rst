.. _flvga:

FeatherLane VGA Demo
====================

An additional VGA demo that was generated using `FeatherLane <https://codeberg.org/TholinVali/FeatherLane>`__.

The VGA horizontal sync signal is output on ``bidir[3]`` and the VGA vertical sync signal is output on ``bidir[4]``. Clocking and reset at the same as the other FeatherLane designs. No other digital IO pads are used.

Analog outputs are allocated as follows:

.. list-table:: Analog pad description
    :name: flvga-analog-pad-description
    :header-rows: 1
    
    * - Pad
      - Usage
    * - ``analog[1]``
      - VGA Red color channel
    * - ``analog[2]``
      - VGA Green color channel
    * - ``analog[3]``
      - VGA Blue color channel
