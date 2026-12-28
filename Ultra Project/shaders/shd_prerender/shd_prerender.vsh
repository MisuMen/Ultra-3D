attribute vec3 in_Position;
attribute vec2 in_TextureCoord;
attribute vec3 in_Normal;
attribute vec4 in_Colour;

varying vec2 v_vTexcoord;
varying vec3 v_vNormal;
varying vec3 v_lNormal;
varying vec4 v_vColour;
varying float v_fDepth;
varying vec3 v_vPosition;

uniform float vtype;

void main() {
    gl_Position = gm_Matrices[MATRIX_WORLD_VIEW_PROJECTION] * vec4( in_Position, 1.);
    v_vNormal = normalize(gm_Matrices[MATRIX_WORLD] * vec4( in_Normal, 0.)).xyz;
	v_lNormal = normalize(gm_Matrices[MATRIX_WORLD_VIEW] * vec4( in_Normal, 0.)).xyz;
	v_fDepth = (gm_Matrices[MATRIX_WORLD_VIEW] * vec4( in_Position, 1.)).z;
	v_vPosition = (gm_Matrices[MATRIX_WORLD] * vec4( in_Position, 1.)).xyz;
    v_vColour = in_Colour;
    v_vTexcoord = in_TextureCoord;
	
	if (vtype > 0.) {
		vec3 expand = (in_Position + (normalize(in_Normal) * 32.));
		gl_Position = gm_Matrices[MATRIX_WORLD_VIEW_PROJECTION] * vec4( expand, 1.);
		v_fDepth = (gm_Matrices[MATRIX_WORLD_VIEW] * vec4( expand, 1.)).z;
		v_vPosition = (gm_Matrices[MATRIX_WORLD] * vec4( expand, 1.)).xyz;
	}
}