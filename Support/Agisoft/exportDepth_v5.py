# This script exports a SCALED DENSE depth map, after MESH stage has been completed, and a scale has been entered.
# If no scale is entered, depth maps have relative scale.
# Exported depth maps are the same size as the original images in the chunk, but compressed. This level of compression does not affect the accuracy needed for color correciton.
# Derya Akkaynak

import Metashape
import sys
import os

# Output folder: leave 'Arguments' empty in the Run Script dialogue and choose the
# folder in the window that opens. A path typed in 'Arguments' still works.
path = " ".join(sys.argv[1:]).strip().strip('"')
if not path:
    path = Metashape.app.getExistingDirectory("Choose the folder for the depth maps (UserData/depthmaps)")
if not path or not os.path.isdir(path):
    raise Exception("The depth maps were not exported, this is not an existing folder: '" + path + "'")

# Select active chunk
chunk = Metashape.app.document.chunk 

# Is the model scaled? If not assign scale of 1
if chunk.transform.scale is None:
    scale = 1
else:
	scale = chunk.transform.scale
		
# Export depth maps for all aligned cameras in chunk		
for camera in chunk.cameras:
	# First check if the camera is aligned
	if camera.transform:
		depth = chunk.model.renderDepth(camera.transform, camera.sensor.calibration)
		depth = depth * scale
		depth = depth.convert(" ","F16")
		compr = Metashape.ImageCompression()
		compr.tiff_compression = Metashape.ImageCompression().TiffCompressionDeflate

		depth.save(path + os.sep + camera.label + ".tif", compression = compr)

print("Depth maps saved in " + path)
