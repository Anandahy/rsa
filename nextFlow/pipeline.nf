#!usr/bin/env nextflow
nextflow.enable.dsl=2

//include{ unzip } from './modules/sentinel2-processing.nf'
include{ translate_blue } from './modules/sentinel2-processing.nf'
include{ translate_green } from './modules/sentinel2-processing.nf'
include{ translate_red } from './modules/sentinel2-processing.nf'
include{ translate_nir2 } from './modules/sentinel2-processing.nf'
include{ emit_nir; emit_re1; emit_re2; emit_re3 } from './modules/sentinel2-processing.nf'
include{ emit_swir1; emit_swir2 } from './modules/sentinel2-processing.nf'
include{ layerstack } from './modules/sentinel2-processing.nf'
include{ rescale } from './modules/sentinel2-processing.nf'
include{ warp } from './modules/sentinel2-processing.nf'
include{ ndvi } from './modules/sentinel2-processing.nf'
include{ mask_ndvi } from './modules/sentinel2-processing.nf'

include{ composite } from './modules/sentinel2-processing.nf'
include{ mosaic } from './modules/sentinel2-processing.nf'

include{ generate_parameters } from './modules/rtm-inversion.nf'
include{ split_parameters } from './modules/rtm-inversion.nf'
include{ simulate_rtm } from './modules/rtm-inversion.nf'
include{ resample_simulation } from './modules/rtm-inversion.nf'
include{ merge_simulations } from './modules/rtm-inversion.nf'
include{ invert_rtm } from './modules/rtm-inversion.nf'

workflow {

    s2_files = Channel.fromPath(params.input.s2)
    | map { [ it, it.baseName ] }
    //| view

    allbands = unzip(s2_files)
    | (translate_blue & translate_green & translate_red & translate_nir2 & emit_re1 & emit_re2 & emit_re3 & emit_nir & emit_swir1 & emit_swir2)
    | mix
    | rescale
    | warp

    composites = allbands
    | filter { tuple -> tuple[0].name.contains('red') || tuple[0].name.contains('nir2') }
    | groupTuple(by: 1)
    | ndvi
    | mix(allbands)
    | groupTuple(by: 1)
    | layerstack
    | map { [ it[0], it[1], it[1].substring(38, 44) ] } // Extract ID from filename
    | groupTuple(by: 2)
    | composite
    //| view

    parameters = generate_parameters()

    spectral_response = Channel.fromPath(params.input.spectral_response)

    simulation = parameters
    | split_parameters
    | flatten
    | simulate_rtm
    | combine(spectral_response)
    | resample_simulation
    | collect
    | merge_simulations
    | combine(parameters)
    | combine(composites)
    //| invert_rtm
    | view

    composites 
    | map {[it[0], "reflectance"]}
    | mix (
        simulation
        |map {[it[0], "simulation"]}
    )
    | groupTuple(by: 1)
    |mosaic
    |view

}
