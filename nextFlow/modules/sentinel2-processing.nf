//step 1: extracting bands from Sentinel-2 SAFE files and resampling them from 10m to 20 m resolution, resampling pattern is 'average'
// blue=B02, green=B03, red=B04, nir2=B08, re1=B05, re2=B06, re3=B07, nir1=B8A, swir1=B11, swir2=B12

process translate_blue {

    label 'gdal'

    input:
        tuple path(safe), val(ID)

    output:
        tuple path('blue.tif'), val(ID)

    script:
    """
    BLUE=`find -L '$safe' -name '*B02_10m.jp2'`
    gdal_translate -tr 20 20 -r 'average' \$BLUE blue.tif
    """

}

process translate_green {

    label 'gdal'

    input:
        tuple path(safe), val(ID)

    output:
        tuple path('green.tif'), val(ID)

    script:
    """
    GREEN=`find -L '$safe' -name '*B03_10m.jp2'`
    gdal_translate -tr 20 20 -r 'average' \$GREEN green.tif
    """

}

process translate_red {

    label 'gdal'

    input:
        tuple path(safe), val(ID)

    output:
        tuple path('red.tif'), val(ID)

    script:
    """
    RED=`find -L '$safe' -name '*B04_10m.jp2'`
    gdal_translate -tr 20 20 -r 'average' \$RED red.tif
    """

}

process translate_nir2 {

    label 'gdal'

    input:
        tuple path(safe), val(ID)

    output:
        tuple path('nir2.tif'), val(ID)

    script:
    """
    NIR2=`find -L '$safe' -name '*B08_10m.jp2'`
    gdal_translate -tr 20 20 -r 'average' \$NIR2 nir2.tif
    """

}


process emit_re1 {

    input:
        tuple path(safe), val(ID)

    output:
        tuple path('re1.tif'), val(ID)

    script:
    """
    RE1=`find -L '$safe' -name '*B05_20m.jp2'`
    cp \$RE1 re1.tif
    """

}


process emit_re2 {

    input:
        tuple path(safe), val(ID)

    output:
        tuple path('re2.tif'), val(ID)

    script:
    """
    RE2=`find -L '$safe' -name '*B06_20m.jp2'`
    cp \$RE2 re2.tif
    """

}


process emit_re3 {

    input:
        tuple path(safe), val(ID)

    output:
        tuple path('re3.tif'), val(ID)

    script:
    """
    RE3=`find -L '$safe' -name '*B07_20m.jp2'`
    cp \$RE3 re3.tif
    """

}


process emit_nir1 {

    input:
        tuple path(safe), val(ID)

    output:
        tuple path('nir1.tif'), val(ID)

    script:
    """
    NIR=`find -L '$safe' -name '*B8A_20m.jp2'`
    cp \$NIR nir1.tif
    """

}


process emit_swir1 {

    input:
        tuple path(safe), val(ID)

    output:
        tuple path('swir1.tif'), val(ID)

    script:
    """
    SWIR1=`find -L '$safe' -name '*B11_20m.jp2'`
    cp \$SWIR1 swir1.tif
    """

}


process emit_swir2 {

    input:
        tuple path(safe), val(ID)

    output:
        tuple path('swir2.tif'), val(ID)

    script:
    """
    SWIR2=`find -L '$safe' -name '*B12_20m.jp2'`
    cp \$SWIR2 swir2.tif
    """

}

//rescaling the bands to 16 bit integer, subtracting 1000 from the original values 
// because the original values are in the range of 1000 to 10000 and we want to have them in the range of 0 to 9000
// this is done to avoid overflow when calculating NDVI
//output is named wiith '-rescaled' suffix

process rescale {

    label 'gdal'

    input:
        tuple path(singleband), val(ID)

    output:
        tuple path("${singleband}-rescaled.tif"), val(ID)

    script:
    """
    gdal_calc.py --calc 'A.astype(numpy.float64)-1000' -A ${singleband} --outfile ${singleband}-rescaled.tif --type Int16 
    """

}


process ndvi {

    label 'gdal'

    input:
        tuple path(rednirfiles), val(ID)

    output:
        tuple path('ndvi.tif'), val(ID)

    script:
    """
    gdal_calc.py --calc '(A-B)/(A+B)*10000' -A nir2*.tif -B red*.tif --outfile ndvi.tif
    """

}

//masking the NDVI values below 3000, this is done to remove the water and cloud pixels
process mask_ndvi {

    label 'gdal'

    input:
        tuple path(ndvi), val(ID)

    output:
        tuple path("${ndvi}-masked.tif"), val(ID)

    script:
    """
    gdal_calc.py --calc 'A*(A>3000)' -A ${ndvi} --outfile ${ndvi}-masked.tif
    """

}


process layerstack {

    label 'gdal'

    input:
        tuple path(allfiles), val(ID)

    output:
        tuple path("${ID}-stack.tif"), val(ID)

    script:
    """
    gdal_merge.py -separate -o ${ID}-stack.tif \
      -co INTERLEAVE=BAND \
      blue*.tif \
      green*.tif \
      red*.tif \
      re1*.tif \
      re2*.tif \
      re3*.tif \
      nir1*.tif \
      nir2*.tif \
      swir1*.tif \
      swir2*.tif \
      ndvi*.tif
    """

}

process composite {

    label 'binary'

    input:
        tuple path(allfiles), val(ID), val(tile)

    output:
        tuple path("${tile}-composite.tif"), val(tile)

    script:
    """
    max-ndvi *.tif  -o ${tile}-composite.tif
    """

}





process unzip {

    input:
        tuple path(zipfile), val(ID)

    output:
        tuple path('*.SAFE'), val(ID)

    script:
    """
    unzip '$zipfile'
    """

}

//process warm insures that all the rasters are in the same projection 
// and resolution: cubic interpolation, 20m resolution, and coordinate reference system defined in params.srs
process warp {
    
    label 'gdal'
    
    input:
        tuple path(singleband), val(ID)

    output:
        tuple path('*-warped.tif'), val(ID)

    script:
    """
    gdalwarp -ot Int16 -r cubic -tr 20 20 -t_srs $params.srs '$singleband' '$singleband'-warped.tif
    """
}


process mosaic {

    label 'gdal'
    
    publishDir "$params.output", mode: 'copy'

    input:
        tuple path(alltiles), val(name)

    output:
        tuple path("${name}-mosaic.tif"), val(name)

    script:
    """
    gdal_merge.py -o ${name}-mosaic.tif *.tif -co INTERLEAVE=BAND -co BIGTIFF=YES -co COMPRESS=ZSTD -co PREDICTOR=2
    gdaladdo ${name}-mosaic.tif --config COMPRESS_OVERVIEW ZSTD
    """
}

