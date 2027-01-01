// Copyright (c) 2027 Hronrad
// SPDX-License-Identifier: MPL-2.0

// Optional authoring tool, not required by the standalone addon.
// node tools/bake.mjs /path/to/threshold/src/lightcone/radiometry.js
import {pathToFileURL} from 'node:url'
import {writeFileSync} from 'node:fs'
import {resolve} from 'node:path'
const {curve,width} = await import(pathToFileURL(resolve(process.argv[2])))
const floats = curve()
if (width!==769 || floats.length!==width*12 || !floats.every(Number.isFinite)) throw Error('Unexpected spectral basis')
const body=Buffer.from(floats.buffer)
writeFileSync(new URL('../addons/facet_lightcone/spectrum.tres',import.meta.url), `[gd_resource type="ImageTexture" load_steps=2 format=3]

[sub_resource type="Image" id="Image_spectral"]
data = {
"data": PackedByteArray(${body.join(', ')}),
"format": "RGBAFloat",
"height": 3,
"mipmaps": false,
"width": ${width}
}

[resource]
image = SubResource("Image_spectral")
`)
