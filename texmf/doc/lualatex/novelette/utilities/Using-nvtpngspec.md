# Documentation for script nvtpngspec, part of Novelette.

## Usage:

Copy script 'nvtpngspec' and its input images to a writeable directory,
somewhere in your home directory.

Command:  sh nvtpngspec filename.png (or filename.jpg)

## Details:

Script 'nvtpngspec' is a shell script, for use in systems that have shell bash, dash,
zsh, or ksh. That includes all Linux, and recent Mac. You may or may not need to
get something from 'brew' on Mac.

If your system is Windows, perhaps it will work in 'Git Bash'
or 'MSYS2/MinGW' but this has not been tested. Better: Use the WSL
(Windows subsystem Linux) with Windows 10+.

The ImageMagick program, v7 or later, is required. Its command 'magick' must be
available to the shell.

The script takes a png or jpg image as input. This image may be
grayscale, RGB, or monochrome. It may not be CMYK. It is not changed by the script.
If the input is RGB, the output will be grayscale.

If the script succeeds, an input image named 'filename.png' or 'filename.jpg'
creates a new image 'filename-nvt.png'.
The new image is structured for PDF/X-1a:2001 conformance.

You may rename the new image, but do not edit it. If ever you do need to edit,
use the script on the edited file.

You may re-name the output file (as long as it is png format). But do not edit it.
If you need to edit, do that in your graphics program, then use the script again
with the edited image.

## Rationale:

PDF/X-1a:2001 restricts the use of images. They may not have an alpha (transparency) channel;
they may not have transforms or corrections (such as gamma); they may not have
a color profile (*.icc). If color, they must be CMYK (not RGB); but that is irrelevant here,
because the script rejects CMYK and changes RGB to grayscale.

Print services expect that images will have a resolution (density) of 300px/in for grayscale,
600px/in for monochrome. They may allow more than that, particularly for monochrome.

Grayscale does not print photo-quality with the process that will be used for
print on demand. Print services advise that grays near white should be forced to white,
and grays near black should be force to black.

The script does all of that.

## Use with Novelette:

The script is intended for use with the Novelette document class, by Terry Lebragleo,
and the LuaLaTeX typesetter. But you may use the script independently, because it does not
require Novelette or any *TeX installation.
