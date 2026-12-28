convert game/vale.png -resize 512x512 \( -size 512x512 xc:black -fill white -draw 'circle 256,256 511,256' \) -alpha off -compose copyopacity -composite game/mini.png
