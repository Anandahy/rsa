#!usr/bin/env nextFlow

process unzip{

    input: 
        path zipfile
    
    output: 
    path '*.SAFE'

    script:
    """
    unzip '$zipfile'
    """
}


process translate_blue {

    input: 
        path safe
    
    output: 
    path 'blue.tif'

    script:
    """
    BLUE=`find -L '$safe' -name '*B02*.jp2'`
    gdal_translate -tr 20 20 -r 'average' \$BLUE blue.tif
    """

}


process translate_red{

    input: 
        path safe
    
    output: 
    path 'red.tif'

    script:
    """
    RED=`find -L '$safe' -name '*B04*.jp2'`
    gdal_translate -tr 20 20 -r 'average' \$RED red.tif
    """

}

process translate_green{

    input: 
        path safe
    
    output: 
    path 'green.tif'

    script:
    """
    GREEN=`find -L '$safe' -name '*B03*.jp2'`
    gdal_translate -tr 20 20 -r 'average' \$GREEN green.tif
    """

}

process translate_IR2{

    input: 
        path safe
    
    output: 
    path 'IR2.tif'

    script:
    """
    IR2=`find -L '$safe' -name '*B08*.jp2'`
    gdal_translate -tr 20 20 -r 'average' \$IR2 IR2.tif
    """

}
 



workflow {
    s2_files= Channel.fromPath(params.input.s2)

    unzip(s2_files)
    translate_blue
    translate_green
    translate_red
    translate_IR2 

}
