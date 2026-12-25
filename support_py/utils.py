"""General helpers of the course code: reading the course data files, reading
and saving images, and figure helpers.

Underwater Colorimetry Course @ IUI Eilat
"""
import os
import types

import cv2
import numpy as np
import scipy.io
import matplotlib
import matplotlib.pyplot as plt


__all__ = [
    "Struct",
    "importdata",
    "loadmat",
    "savemat",
    "readImage",
    "saveImage",
    "montage",
    "setFigureStyle",
]


class Struct(types.SimpleNamespace):
    """A record with named fields: s.name and s['name'] are the same field."""

    def __getitem__(self, name):
        return getattr(self, name)

    def __setitem__(self, name, value):
        setattr(self, name, value)

    def fieldnames(self):
        return list(vars(self))


# ---------------------------------------------------------------------------
# Data files
# ---------------------------------------------------------------------------
def importdata(filename):
    """Reads a comma-separated text file of numbers.

    A file that holds only numbers is returned as an array.
    A file with header lines or text columns is returned as a Struct:
        s.data      the numbers (rows x columns)
        s.textdata  the lines that came before the numbers

    The numbers are the columns that come after the last text column. In the
    light casts the first three columns are dates, so s.data starts at the
    fourth column of the file.
    """
    with open(filename, "r", encoding="latin-1") as f:
        lines = f.read().rstrip().splitlines()

    # The table is the block of lines with the same number of commas at the end of the file
    commas = [line.count(",") for line in lines]
    first = len(lines) - 1
    while first > 0 and commas[first - 1] == commas[-1]:
        first -= 1
    table = np.genfromtxt(lines[first:], delimiter=",", comments=None, ndmin=2)   # text becomes NaN

    is_text = np.isnan(table)
    n_header = int(np.argmin(is_text.all(axis=1)))                 # lines of column names
    text_columns = np.flatnonzero(is_text[n_header:].any(axis=0))
    n_text = text_columns.max() + 1 if text_columns.size else 0
    data = table[n_header:, n_text:]

    if first + n_header == 0 and n_text == 0:
        return data
    return Struct(data=data, textdata=lines[:first + n_header])


def loadmat(filename):
    """Reads a MATLAB .mat file with scipy.io.loadmat and returns its
    variables as a Struct.

    MATLAB structs become Structs, and cell arrays of text become arrays of
    strings, e.g. S.colors[3, 0] is 'white'.
    """
    def convert(value):
        if isinstance(value, scipy.io.matlab.mat_struct):
            return Struct(**{name: convert(getattr(value, name)) for name in value._fieldnames})
        return value

    raw = scipy.io.loadmat(filename, squeeze_me=True, struct_as_record=False, mat_dtype=True)
    return Struct(**{name: convert(value) for name, value in raw.items() if not name.startswith("__")})


def savemat(filename, **variables):
    """Saves variables to a MATLAB .mat file with scipy.io.savemat:
        savemat(filename, masks=masks)
    Structs are saved as MATLAB structs. The file can be read back with
    loadmat, and in MATLAB.
    """
    def convert(value):
        if isinstance(value, Struct):
            return {name: convert(v) for name, v in vars(value).items()}
        return value

    os.makedirs(os.path.dirname(os.path.abspath(filename)), exist_ok=True)
    scipy.io.savemat(filename, {name: convert(v) for name, v in variables.items()}, do_compression=True)


# ---------------------------------------------------------------------------
# Images
# ---------------------------------------------------------------------------
def _as_float(I):
    """Image values as floats in the range 0-1: integer images are divided by
    the largest value of their type."""
    I = np.asarray(I)
    if I.dtype.kind == "u":
        return I / np.iinfo(I.dtype).max
    return I.astype(float)


def readImage(filename):
    """Reads an image file (png, jpg, tif) with OpenCV.

    Returns rows x columns x 3 in R, G, B order. The values stay as they are
    in the file: 0-255 (uint8) for a JPG, 0-65535 (uint16) for the linear
    images.
    """
    if not os.path.isfile(filename):
        # case-insensitive match of the file name (as on Windows and macOS)
        folder, name = os.path.split(os.path.abspath(filename))
        same = [f for f in (os.listdir(folder) if os.path.isdir(folder) else []) if f.lower() == name.lower()]
        if not same:
            raise FileNotFoundError("File not found: %s" % filename)
        filename = os.path.join(folder, same[0])
    I = cv2.imdecode(np.fromfile(filename, dtype=np.uint8), cv2.IMREAD_UNCHANGED)
    if I is None:
        raise ValueError("This file could not be read as an image: %s" % filename)
    if I.ndim == 3:   # OpenCV keeps the channels as B, G, R
        I = cv2.cvtColor(I, cv2.COLOR_BGRA2RGB if I.shape[2] == 4 else cv2.COLOR_BGR2RGB)
    return I


def saveImage(I, filename):
    """Saves an image (R, G, B order) to a file with OpenCV. The file type is
    taken from the extension.

    uint8 and uint16 values are saved as they are. Floating point values in
    the range 0-1 are saved with 8 bits.
    """
    os.makedirs(os.path.dirname(os.path.abspath(filename)), exist_ok=True)
    I = np.asarray(I)
    if I.dtype.kind in "fb":
        I = np.uint8(np.clip(I, 0, 1) * 255 + 0.5)
    if I.ndim == 3:
        I = cv2.cvtColor(I, cv2.COLOR_RGB2BGR)
    ok, encoded = cv2.imencode(os.path.splitext(filename)[1], I)
    if not ok:
        raise ValueError("The image could not be saved to %s" % filename)
    encoded.tofile(filename)


# ---------------------------------------------------------------------------
# Figures
# ---------------------------------------------------------------------------
def montage(images, size=None):
    """Shows several images in one figure.

    images : a list of images. Floating point values outside 0-1 are clipped
             for display.
    size   : (rows, columns) of the grid. Default: one row.
    Returns the figure.
    """
    n_rows, n_cols = size if size is not None else (1, len(images))
    fig, axes = plt.subplots(n_rows, n_cols, squeeze=False)
    for ax in axes.ravel():
        ax.axis("off")
    for image, ax in zip(images, axes.ravel()):
        ax.imshow(np.clip(_as_float(image), 0, 1), cmap="gray", vmin=0, vmax=1)
    fig.subplots_adjust(wspace=0.01, hspace=0.01, left=0.02, right=0.98, bottom=0.08, top=0.92)
    return fig


def setFigureStyle():
    """Sets the default figure style of the course: figure size, resolution,
    white background, font size and line width, and how figures are saved."""
    matplotlib.rcParams.update({
        "figure.figsize": (12, 7),
        "figure.dpi": 80,
        "figure.facecolor": "w",
        "axes.facecolor": "w",
        "font.size": 13,
        "lines.linewidth": 1.5,
        "savefig.facecolor": "w",
        "savefig.dpi": 150,
        "savefig.bbox": "tight",
    })
