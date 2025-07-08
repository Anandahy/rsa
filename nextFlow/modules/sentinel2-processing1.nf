#!/usr/bin/env nextflow


process unzip{

    input: 
        tuple path(zipfile), val (ID)
    
    output:
        tuple path('*.SAFE'), val(ID)

    script:
    """
    unzip '$zipfile'
    """
}


process translate_blue {

    input: 
        tuple path (safe), val(ID)
    
    output: 
         tuple path ('blue.tif'), val(ID)

    script:
    """
    BLUE=`find -L "$safe" -name '*B02_10m.jp2'`
    gdal_translate -tr 20 20 -r 'average' \$BLUE blue.tif
    """

}


process translate_red{

    input: 
        tuple path (safe), val(ID)
    
    output: 
         tuple path ('red.tif'), val(ID)

    script:
    """
    RED=`find -L "$safe" -name '*B04_10m.jp2'`
    gdal_translate -tr 20 20 -r 'average' \$RED red.tif
    """

}

process translate_green{

    input: 
        tuple path (safe), val(ID)
    
    output: 
         tuple path ('green.tif'), val(ID)

    script:
    """
    GREEN=`find -L "$safe" -name '*B03_10m.jp2'`
    gdal_translate -tr 20 20 -r 'average' \$GREEN green.tif
    """

}


process translate_ir2{

    input: 
        tuple path (safe), val(ID)
    
    output: 
         tuple path ('ir2.tif'), val(ID)

    script:
    """
    IR2=`find -L "$safe" -name '*B8A_20m.jp2'`
    gdal_translate -tr 20 20 -r 'average' \$IR2 ir2.tif
    """

}

process emit_re1 {

    input:
        tuple path(safe), val(ID)
    output:
        tuple path('re1.tif'), val(ID)

    script:
    """
    RE1=`find -L "$safe" -name '*B05_20m.jp2'`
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
    IR2=`find -L "$safe" -name '*B06_20m.jp2'`
    cp \$IR2 re2.tif
    """


}

process emit_re3 {

    input:
        tuple path(safe), val(ID)
    output:
        tuple path('re3.tif'), val(ID)

    script:
    """
    RE3=`find -L "$safe" -name '*B07_20m.jp2'`
    cp \$RE3 re3.tif
    """

}


process emit_ir1 {

    input:
        tuple path(safe), val(ID)
    output:
        tuple path('ir1.tif'), val(ID)

    script:
    """
    IR1=`find -L "$safe" -name '*B8A_20m.jp2'`
    cp \$IR1 ir1.tif
    """

}

process emit_swir1 {

    input:
        tuple path(safe), val(ID)
    output:
        tuple path('swir1.tif'), val(ID)

    script:
    """
    SWIR1=`find -L "$safe" -name '*B11_20m.jp2'`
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
    SWIR2=`find -L "$safe" -name '*B12_20m.jp2'`
    cp \$SWIR2 swir2.tif
    """
}



process ndvi {

    input: 
        tuple path(rednirfiles), val(ID)
    output:
        tuple path('ndvi.tif'), val(ID)
    script:
    """
    gdal_calc.py -A ir2* -B red* --calc '(A-B)/(A+B)*10000' --outfile ndvi.tif
    """
}

process maskndvi {

    input: 
        tuple path(ndvi), val(ID)
    output:
        tuple path('ndvi_masked.tif'), val(ID)
    script:
    """
    gdal_calc.py -A ${ndvi} --calc 'A*(A>3000)' --outfile ndvi_masked.tif
    """
}


process rescale {

    input: 
        tuple path(singleband), val(ID)
    output:
        tuple path('*rescale.tif'), val(ID)
    script:
    """
    gdal_calc.py --calc 'A-1000' -A '$singleband' --outfile '$singleband'-rescale.tif --allBands A --type Int16
    """
}

process composite {

    input:
        tuple path(allfiles), val(ID), val(tile)

    output:
        tuple path("${tile}-composite.tif"), val(tile)
        
    script:
    """
    max-ndvi *.tif -o ${tile}-composite.tif 
    """
}

process mosaic {
    publishDir "${params.output}", mode: 'copy'
    input:
        tuple path(alltiles), val(ID)
    output:
        tuple path("${ID}-mosaic.tif"), val(ID)

    script:
    """
    gdal_merge.py -o ${name}-mosaic.tif -co INTERLEAVE=BAND *.tif 
    """

}

process layerstack {

    input:
        tuple path(bands), val(ID)
    output:
        tuple path("${ID}-stack.tif"), val(ID)
        publishDir 'results', mode: 'copy'

    script:
    """
    gdal_merge.py -seperate -o ${ID}-stack.tif \
    -co INTERLEAVE=BAND \
     blue* green* red* re1* re2* re3* ir1* ir2* swir1* swir2* ndvi* ndvi_masked.tif
    """
}