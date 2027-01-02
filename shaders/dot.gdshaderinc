// A dot is a point: one corner to work out. Where it is wide, long, or lies slantwise on something it is a
// little square with four of them (SQUARES: scripts/dots.gd). `size` is half as wide as it is, in metres.
// (A shader that writes POINT_SIZE draws everything as points, a square too: so it is one or the other.)
#ifdef SQUARES
#define CORNER(size) (VERTEX.xy * (size))
#define DOT_SIZE(size, depth)
#define DOT_UV UV
#else
#define CORNER(size) vec2(0.0)
#define DOT_SIZE(size, depth) POINT_SIZE = (size) * abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y / max(depth, 0.01);
#define DOT_UV POINT_COORD
#endif
