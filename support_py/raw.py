"""RAW image conversion (Lab 1): Python versions of dng2tiff, tiff2png,
tiff2png_par and writeTextFile.

Underwater Colorimetry Course @ IUI Eilat
"""
import os
import platform
import stat
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor

import cv2

from .utils import readImage, saveImage


__all__ = [
    "dng2tiff",
    "tiff2png",
    "tiff2png_par",
    "writeTextFile",
]


def writeTextFile(saveFolder, fileName, writeText):
    """Saves numbers to a new text file (or overwrites an existing one), one
    number in each line. The extension .txt is added to fileName."""
    values = writeText if isinstance(writeText, (list, tuple)) else [writeText]
    with open(os.path.join(saveFolder, fileName + ".txt"), "w", newline="\n") as f:
        for value in values:
            f.write("%d\n" % value)


def _dng_validate():
    """Path of the dng_validate executable for the current operating system."""
    folder = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "Support", "dngOneExeSDK")
    system = platform.system()
    if system == "Windows":
        names = ["dng_validate.exe"]
    elif system == "Linux":
        names = ["dng_validate_linux"]
    else:
        raise OSError("The conversion of DNG files runs on Windows and Linux only. "
                      "On a Mac, do this step in Google Colab.")
    for name in names:
        exe = os.path.join(folder, name)
        if os.path.isfile(exe):
            if system != "Windows" and not os.access(exe, os.X_OK):
                os.chmod(exe, os.stat(exe).st_mode | stat.S_IXUSR | stat.S_IXGRP | stat.S_IXOTH)
            return exe
    raise FileNotFoundError("The conversion program %s was not found in %s" % (names[0], folder))


def dng2tiff(dngPath, tiffSavePath, stage=4):
    """Converts every .dng image in the folder dngPath to a linear .tif image
    in the folder tiffSavePath.

    Performs steps 1-4 of the pipeline from Karaimer & Brown:

    Karaimer, Hakki Can, and Michael S. Brown. ECCV 2016
    "A software platform for manipulating the camera imaging pipeline."

    Based on the MATLAB function by Derya Akkaynak 2019, optimized by Eythan
    Haimov 2026 for the Underwater Colorimetry course in IUI.
    """
    dngPath = os.path.abspath(str(dngPath))
    tiffSavePath = os.path.abspath(str(tiffSavePath))
    if not os.path.isdir(dngPath):
        raise FileNotFoundError("Input folder not found: %s" % dngPath)
    os.makedirs(tiffSavePath, exist_ok=True)

    dngFiles = sorted(f for f in os.listdir(dngPath) if f.lower().endswith(".dng"))
    if not dngFiles:
        print("Warning: No .dng files in %s" % dngPath)
        return

    exe = _dng_validate()

    def convert(name):
        outFile = os.path.join(tiffSavePath, os.path.splitext(name)[0] + ".tif")
        return subprocess.run([exe, "-16", "-3", outFile, os.path.join(dngPath, name)], cwd=workFolder,
                              stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL).returncode

    # dng_validate reads its settings files from the working directory
    with tempfile.TemporaryDirectory(prefix="dng2tiff_") as workFolder:
        writeTextFile(workFolder, "wbAndGainSettings", [1, 0, 0, 0])
        writeTextFile(workFolder, "rwSettings", 0)
        writeTextFile(workFolder, "stageSettings", stage)
        writeTextFile(workFolder, "cam_settings", 0)
        writeTextFile(workFolder, "lastStage", stage)

        # Convert the images in parallel
        for name in dngFiles:
            print("Converting %s" % name)
        with ThreadPoolExecutor(os.cpu_count()) as pool:
            status = list(pool.map(convert, dngFiles))

    for name, code in zip(dngFiles, status):
        if code != 0:
            print("dng2tiff: failed to convert %s (exit code %s)" % (name, code), file=sys.stderr)


def tiff2png(pngPath, tiffPath):
    """Saves a smaller copy (30% of the width and height) of every .tif image
    in the folder tiffPath, as a .png in the folder pngPath. The images stay
    linear, with 16 bits."""
    os.makedirs(pngPath, exist_ok=True)
    files = sorted(f for f in os.listdir(tiffPath) if f.lower().endswith(".tif"))
    for name in files:
        I = readImage(os.path.join(tiffPath, name))
        small = cv2.resize(I, None, fx=0.3, fy=0.3, interpolation=cv2.INTER_AREA)
        saveImage(small, os.path.join(pngPath, name[:-4] + ".png"))


def tiff2png_par(pngPath, tiffPath):
    """Same as tiff2png. Kept for compatibility with the MATLAB function of the
    same name."""
    tiff2png(pngPath, tiffPath)
