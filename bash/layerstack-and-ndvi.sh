#!/bin/bash

# unzip Sentinel-2 image
unzip $1

# get bands (path)
BLUE=$(find . -name '*B02_10m.jp2')
GREEN=$(find . -name '*B03_10m.jp2')
RED=$(find . -name '*B04_10m.jp2')
RE1=$(find . -name '*B05_20m.jp2')
RE2=$(find . -name '*B06_20m.jp2')
RE3=$(find . -name '*B07_20m.jp2')
NIR1=$(find . -name '*B08_10m.jp2')
NIR2=$(find . -name '*B8A_20m.jp2')
SWIR1=$(find . -name '*B11_20m.jp2')
SWIR2=$(find . -name '*B12_20m.jp2')

echo "my file is $BLUE"
echo "my file is $GREEN"
echo "my file is $RED"
echo "my file is $RE1"
echo "my file is $RE2"
echo "my file is $RE3"
echo "my file is $NIR1"
echo "my file is $NIR2"
echo "my file is $SWIR1"
echo "my file is $SWIR2"

# resample 10m bands to 20m
echo "resampling"
BLUE_20="${BLUE/"10m.jp2"/"20m.jp2"}"
GREEN_20="${GREEN/"10m.jp2"/"20m.jp2"}"
RED_20="${RED/"10m.jp2"/"20m.jp2"}"
NIR1_20="${NIR1/"10m.jp2"/"20m.jp2"}"

gdal_translate $BLUE $BLUE_20 -tr 20 20 -r average
gdal_translate $GREEN $GREEN_20 -tr 20 20 -r average
gdal_translate $RED $RED_20 -tr 20 20 -r average
gdal_translate $NIR1 $NIR1_20 -tr 20 20 -r average

BLUE="$BLUE_20"
GREEN="$GREEN_20"
RED="$RED_20"
NIR1="$NIR1_20"

# create layerstack
echo "creating layerstack"
gdal_merge.py -o stack.tif -ot Int16 -separate $BLUE $GREEN $RED $RE1 $RE2 $RE3 $NIR1 $NIR2 $SWIR1 $SWIR2

# rescale the reflectance
echo "rescaling"
gdal_calc.py --calc='A-1000' --allBands=A --co COMPRESS=ZSTD --co PREDICTOR=1 --outfile=layerstack.tif -A stack.tif
rm stack.tif

# compute ndvi
echo "computing NDVI"
gdal_calc.py --calc='(A-B)/(A+B)*10000' --type=Int16 --outfile='ndvi.tif' -A layerstack.tif --A_band=8 -B layerstack.tif --B_band=3
