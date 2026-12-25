"""Image formation and colorimetry (Labs 1, 2 and 4): Python versions of
getradiance, get_UW_radiance, visualizeColor, visualizeColorChecker,
visualizeDGK, XYZ2ProPhoto and formatFigure, and of the MATLAB functions
xyz2rgb and plotChromaticity.

Underwater Colorimetry Course @ IUI Eilat
"""
import os

import numpy as np
import matplotlib.pyplot as plt
from matplotlib.path import Path

from .utils import importdata


__all__ = [
    "getradiance",
    "get_UW_radiance",
    "visualizeColor",
    "visualizeColorChecker",
    "visualizeDGK",
    "xyz2rgb",
    "XYZ2ProPhoto",
    "plotChromaticity",
    "formatFigure",
]


def getradiance(reflectance, light, observer):
    """Calculates radiance from given reflectance, light and observer spectra.

    reflectance : M x N, M reflectances (24 for a Macbeth ColorChecker) at N wavelengths
    light       : N values, the light spectrum
    observer    : N x 3, the camera sensitivities (R, G, B) or the standard observer

    Returns M x 3: one triplet for each reflectance.
    """
    reflectance = np.atleast_2d(np.asarray(reflectance, dtype=float))
    light = np.asarray(light, dtype=float).ravel()
    observer = np.asarray(observer, dtype=float)
    return (reflectance * light[None, :]) @ observer


def get_UW_radiance(reflectance, light, Kd, D, c, z, b, observer):
    """Calculates the underwater image formation model.

    reflectance : M x N (M is 24 for a Macbeth ColorChecker and 18 for DGK)
    light       : N values, the light spectrum at the surface
    Kd, c, b    : N values each, the coefficients of the water type
    D           : depth of the chart below the surface (meters)
    z           : viewing distance (meters)
    observer    : N x 3, the camera sensitivities

    Returns Ic, Dc, Bc:
        Dc : M x 3, the direct signal
        Bc : 1 x 3, the backscatter (the same for all patches)
        Ic : M x 3, the underwater image, Dc + Bc

    Based on the MATLAB function by Amir Hadad
    """
    reflectance = np.atleast_2d(np.asarray(reflectance, dtype=float))
    light = np.asarray(light, dtype=float).ravel()
    Kd = np.asarray(Kd, dtype=float).ravel()
    c = np.asarray(c, dtype=float).ravel()
    b = np.asarray(b, dtype=float).ravel()
    observer = np.asarray(observer, dtype=float)

    Dc = (reflectance * light[None, :] * np.exp(-Kd * D)[None, :] * np.exp(-c * z)[None, :]) @ observer
    Bc = ((b / c) * (light * np.exp(-Kd * D)) * (1 - np.exp(-c * z)))[None, :] @ observer
    Ic = Dc + Bc
    return Ic, Dc, Bc


def visualizeColor(RGB, M=500):
    """An M x M image filled with one color."""
    RGB = np.asarray(RGB, dtype=float).ravel()
    return np.tile(RGB[None, None, :3], (M, M, 1))


def visualizeColorChecker(RGB):
    """Arranges 24 RGB triplets (24 x 3, in the usual order of a Macbeth
    ColorChecker) as an image of the chart: 4 rows of 6 patches."""
    RGB = np.asarray(RGB, dtype=float)
    return np.kron(RGB[:24].reshape(4, 6, 3), np.ones((100, 100, 1)))


def visualizeDGK(RGB):
    """Arranges 18 RGB triplets (18 x 3) as an image of the DGK chart:
    3 rows of 6 patches."""
    RGB = np.asarray(RGB, dtype=float)
    return np.kron(RGB[:18].reshape(3, 6, 3), np.ones((100, 100, 1)))


# ---------------------------------------------------------------------------
# XYZ to sRGB, like MATLAB's xyz2rgb
# ---------------------------------------------------------------------------
# XYZ (D65) to linear sRGB, from http://brucelindbloom.com (Math, RGB/XYZ matrices)
_XYZ2RGB = np.array([[3.2404542, -1.5371385, -0.4985314],
                     [-0.9692660, 1.8760108, 0.0415560],
                     [0.0556434, -0.2040259, 1.0572252]])


def xyz2rgb(xyz):
    """Converts CIE XYZ values to sRGB, like MATLAB's xyz2rgb(xyz).

    xyz : N x 3 (or an image, rows x columns x 3). The white point is D65.
    Returns sRGB values of the same shape. Values outside 0-1 are kept
    (colors that sRGB cannot show), as in MATLAB.
    """
    xyz = np.asarray(xyz, dtype=float)
    linear = xyz @ _XYZ2RGB.T
    a = np.abs(linear)
    encoded = np.where(a <= 0.0031308, 12.92 * a, 1.055 * np.power(a, 1.0 / 2.4) - 0.055)
    return np.sign(linear) * encoded


def XYZ2ProPhoto(inImg):
    """Converts an XYZ image (rows x columns x 3, under D50) to a wide gamut
    RGB space. Transformation taken from http://brucelindbloom.com (Math,
    RGB/XYZ matrices). Negative values are set to 0.

    Based on the MATLAB function by Derya Akkaynak (MIT License, 2013)
    """
    inImg = np.asarray(inImg, dtype=float)
    M = np.array([[1.4628067, -0.1840623, -0.2743606],
                  [-0.5217933, 1.4472381, 0.0677227],
                  [0.0349342, -0.0968930, 1.2884099]])
    RGB = inImg @ M.T
    RGB[RGB <= 0] = 0
    return RGB


# ---------------------------------------------------------------------------
# Chromaticity diagram, in place of MATLAB's plotChromaticity
# ---------------------------------------------------------------------------
def _spectral_locus():
    here = os.path.dirname(os.path.abspath(__file__))
    table = importdata(os.path.join(os.path.dirname(here), "CourseData", "StandardObserver", "CIEStandardObserver.csv"))
    table = table[(table[:, 0] >= 380) & (table[:, 0] <= 700)]
    total = table[:, 1:4].sum(axis=1)
    return table[:, 0], table[:, 1] / total, table[:, 2] / total


def plotChromaticity(ax=None):
    """Draws the CIE 1931 chromaticity diagram (x, y), in color.

    Returns the axes, so more points can be plotted on top:
        ax = plotChromaticity()
        ax.plot(x, y, 'go')
    """
    if ax is None:
        _, ax = plt.subplots(figsize=(9, 9))
    _, x, y = _spectral_locus()
    outline = np.column_stack([x, y])

    n = 700
    gx, gy = np.meshgrid(np.linspace(0, 0.85, n), np.linspace(0, 0.85, n))
    safe_y = np.maximum(gy, 1e-6)
    XYZ = np.stack([gx / safe_y, np.ones_like(gx), (1 - gx - gy) / safe_y], axis=-1)
    linear = XYZ @ _XYZ2RGB.T
    linear = np.clip(linear, 0, None)
    linear = linear / np.maximum(linear.max(axis=-1, keepdims=True), 1e-12)
    rgb = np.where(linear <= 0.0031308, 12.92 * linear, 1.055 * np.power(linear, 1 / 2.4) - 0.055)
    inside = Path(outline).contains_points(np.column_stack([gx.ravel(), gy.ravel()])).reshape(gx.shape)
    rgba = np.dstack([rgb, inside.astype(float)])

    ax.imshow(rgba, extent=[0, 0.85, 0, 0.85], origin="lower", interpolation="bilinear", zorder=1)

    ax.set_xlim(0, 0.85)
    ax.set_ylim(0, 0.85)
    ax.set_aspect("equal")
    ax.set_xlabel("x")
    ax.set_ylabel("y")
    ax.grid(True, color="0.8", linewidth=0.8, zorder=0)
    ax.set_axisbelow(True)
    return ax


def formatFigure(ax=None):
    """Thick axes lines and large text, for the chromaticity figure."""
    if ax is None:
        ax = plt.gca()
    fig = ax.figure
    fig.patch.set_facecolor("w")
    ax.set_facecolor("w")
    for name, side in ax.spines.items():
        side.set_linewidth(3)
        side.set_visible(name in ("left", "bottom"))
    ax.tick_params(labelsize=18, width=3)
    ax.xaxis.label.set_size(18)
    ax.yaxis.label.set_size(18)
    ax.grid(False)
