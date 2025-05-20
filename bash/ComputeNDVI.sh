#!/usr/bin/bash

unzip $1 

BLUE=$(find . -name '*B02_10m.jp2')
GREEN=$(find . -name '*B03_10m.jp2')
RED=$(find . -name '*B04_10m.jp2')
RE1=$(find . -name '*B05_20m.jp2')
RE2=$(find . -name '*B06_20m.jp2')
RE3=$(find . -name '*B07_20m.jp2')
IR1=$(find . -name '*B8A_20m.jp2')
IR2=$(find . -name '*B08_10m.jp2')
SWIR1=$(find . -name '*B11_20m.jp2')
SWIR2=$(find . -name '*B12_20m.jp2')

echo "my file is $BLUE"
echo "my file is $GREEN"   
echo "my file is $RED"
echo "my file is $RE1"
echo "my file is $RE2"
echo "my file is $RE3"
echo "my file is $IR1"
echo "my file is $IR2"
echo "my file is $SWIR1"
echo "my file is $SWIR2"


#resample 10 m to 20 
gdal_translate -tr 20 20 -r 'average' $BLUE blue.tif
gdal_translate -tr 20 20 -r 'average' $GREEN green.tif
gdal_translate -tr 20 20 -r 'average' $RED red.tif
gdal_translate -tr 20 20 -r 'average' $IR2 nir2.tif

#compute layerstack
echo "creating layer stack"
gdal_merge.py -separate -o stack.tif -co INTERLEAVE=BAND blue.tif green.tif red.tif $RE1 $RE2 $RE3 $IR1 nir2.tif $SWIR1 $SWIR2

#rescale the reflectance 
echo "rescaling the reflectance"
gdal_calc.py -A stack.tif --calc="A-1000" --outfile stack_rescaled.tif --allBands A --type Int16

#compute ndvi
echo "computing ndvi"
gdal_calc.py --calc="(B-A)/(B+A)*10000"  -A stack_rescaled.tif -B stack_rescaled.tif --A_band 8 --B_band 3 --outfile="ndvi_result.tif"


