// Distance from the dipped axis in vertical beam radii. Use the same
// cone for the shaft in air, the light in fog and its footprint on a face.
float air_beam_y(float ahead, float height) {
	return (height + 0.075 * ahead) / (0.42 + 0.19 * ahead);
}

float air_beam_height(float ahead, float height) {
	return 1.0 - smoothstep(0.18, 1.25, abs(air_beam_y(ahead, height)));
}
