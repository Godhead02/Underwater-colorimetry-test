"""Support functions of the Underwater Colorimetry course, in Python.

The course functions have the same names and inputs as the MATLAB functions
in the Support folder.

Usage:
    from support_py import *

Underwater Colorimetry Course @ IUI Eilat
"""
from . import utils as _utils, light as _light, color as _color, chart as _chart, raw as _raw
from .utils import *
from .light import *
from .color import *
from .chart import *
from .raw import *
from .course import setup

__all__ = _utils.__all__ + _light.__all__ + _color.__all__ + _chart.__all__ + _raw.__all__ + ["setup"]
