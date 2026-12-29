# camera

Takes photos with a webcam on USB, and changes its settings.

    camera [OPTIONS] list
    camera [OPTIONS] show
    camera [OPTIONS] photo [FILE]
    camera [OPTIONS] set NAME=VALUE...

- `camera`, or `camera list`: which cameras there are, with their numbers
- `camera show`: the sizes of its pictures, and what can be set
- `camera photo`: takes a photo. The name says what it will be: `.jpg` or `.png`. Without a name it
  is `Photo 2026-12-29 14.03.22.jpg` in this folder
- `camera set brightness=20 mains=50`: changes settings. `usual` as a value is what the
  maker of the camera has chosen. What the camera does by itself has a name that ends in `-auto`,
  and as long as that is `on`, many cameras do not let you choose the value next to it:
  `camera set exposure-auto=off exposure=300`

The camera keeps its settings until it is unplugged. Some forget them earlier.

- `-d CAMERA`: this camera, by its number or a part of its name. Without it, it is the first one
- `-s SIZE`: a photo of this size, like `1280x720`. Without it, it is the largest
- `-w SECONDS`: looks for so long before it takes the photo, `1` if you do not say it. In the
  first moments many cameras are still finding out how bright it is
- `-f`: overwrites a file that is there already
- `-q`: says nothing but errors

Only one program at a time can use a camera. There is a [window](../programs/camera.md) too, in
which you see what the camera sees.
