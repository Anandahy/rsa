#!usr/bin/env nextflow

process unzip {

    input:
        path zipfile

    output:
        path '*.SAFE'
    
    script:
    """
    unzip '$zipfile'
    """

}

process translateBlue {

    input:
        path safe

    output:
        path 'blue.tif'
    
    script:
    """
    BLUE=\$(find -L '$safe' -name '*B02_10m.jp2')
    gdal_translate -tr 20 20 -r average \$BLUE blue.tif
    """

}

process translateGreen {

    input:
        path safe

    output:
        path 'green.tif'
    
    script:
    """
    GREEN=\$(find -L '$safe' -name '*B03_10m.jp2')
    gdal_translate -tr 20 20 -r average \$GREEN green.tif
    """

}

process translateRed {

    input:
        path safe

    output:
        path 'red.tif'
    
    script:
    """
    RED=\$(find -L '$safe' -name '*B04_10m.jp2')
    gdal_translate -tr 20 20 -r average \$RED red.tif
    """

}

process sayHello {

    publishDir 'results', mode: 'copy'

    input:
        path greeting

    output:
        path '*-output.txt'
    
    script:
    """
    echo '$greeting' > '$greeting-output.txt'
    """

}

workflow {

    s2_files = Channel.fromPath(params.input.s2)

    //unzip(s2_files) | 
    //translateBlue | 
    //translateGreen | 
    //translateRed

    extracted = unzip(s2_files)
    blue = translateBlue(extracted)
    green = translateGreen(extracted)
    red = translateRed(extracted)

}
