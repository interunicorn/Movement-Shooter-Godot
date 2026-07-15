shader_type spatial;

uniform vec3 bg_color : source_color = vec3(0.15, 0.15, 0.15);
uniform vec3 grid_color : source_color = vec3(0.4, 0.4, 0.4);
uniform float grid_scale = 10.0;
uniform float line_thickness = 1.0;

void fragment() {
    vec2 uv = UV * grid_scale;

    vec2 grid = abs(fract(uv - 0.5) - 0.5) / fwidth(uv);
    float line = min(grid.x, grid.y);

    float c = 1.0 - min(line / line_thickness, 1.0);
    
    ALBEDO = mix(bg_color, grid_color, c);
}
