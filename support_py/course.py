"""Setup of a lab notebook: locates the course folder and creates the user data
and output folders.

Underwater Colorimetry Course @ IUI Eilat
"""
import os
import shutil
import stat
import sys

from .utils import setFigureStyle

__all__ = ["setup"]

# Google Drive folder of the user files, on Colab
DRIVE_FOLDER = "/content/drive/MyDrive/Underwater-colorimetry"


def _on_colab():
    return "google.colab" in sys.modules


def setup(lab):
    """Prepares the folders of a lab. Called once, in the Setup cell of a notebook.

        courseFolder, userFolder, outputFolder = setup('Lab1')

    lab : name of the lab, e.g. 'Lab1' or 1. Any other name, e.g. 'Project',
          gives the output folder Outputs/<name>.

    Returns:
        courseFolder : the course folder (CourseData and the support functions)
        userFolder   : UserData, the folder of the user images and files
        outputFolder : Outputs/<lab>, where the figures of the lab are saved

    Local run: UserData and Outputs are inside the course folder.
    Google Colab: UserData and Outputs are on Google Drive, in the folder
    Underwater-colorimetry, because the session storage is temporary.
    """
    lab = str(lab).strip()
    if lab.isdigit():                       # setup(1) is the same as setup('Lab1')
        lab = "Lab" + lab
    elif lab.lower().startswith("lab"):
        lab = "Lab" + lab[3:]
    courseFolder = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

    if _on_colab():
        filesFolder = DRIVE_FOLDER
        try:
            from google.colab import drive
            drive.mount("/content/drive")
            os.makedirs(filesFolder, exist_ok=True)
        except Exception as problem:
            filesFolder = "/content/Underwater-colorimetry-files"
            print("WARNING: Google Drive was not connected (%s)." % problem)
            print("Your files are kept in %s for now. They are DELETED when the session ends: "
                  "download what you need before you close the notebook!" % filesFolder)
    else:
        filesFolder = courseFolder

    userFolder = os.path.join(filesFolder, "UserData")
    outputFolder = os.path.join(filesFolder, "Outputs", lab)
    for name in ("dng", "jpg", "png", "tiff"):
        os.makedirs(os.path.join(userFolder, name), exist_ok=True)
    os.makedirs(outputFolder, exist_ok=True)

    # Colab: copy the sample images of the course to UserData (existing files are kept)
    if filesFolder != courseFolder:
        samples = os.path.join(courseFolder, "UserData", "jpg")
        if os.path.isdir(samples):
            for name in os.listdir(samples):
                target = os.path.join(userFolder, "jpg", name)
                if not name.startswith(".") and not os.path.exists(target):
                    shutil.copy2(os.path.join(samples, name), target)

    # Linux: make the RAW converter executable
    program = os.path.join(courseFolder, "Support", "dngOneExeSDK", "dng_validate_linux")
    if os.path.isfile(program) and os.name != "nt":
        try:
            os.chmod(program, os.stat(program).st_mode | stat.S_IXUSR | stat.S_IXGRP | stat.S_IXOTH)
        except OSError:
            pass

    setFigureStyle()

    if filesFolder != courseFolder:
        print("Your files (UserData and Outputs) are in: %s" % filesFolder)
    print("Setup complete. Continue to the next section.")
    return courseFolder, userFolder, outputFolder
