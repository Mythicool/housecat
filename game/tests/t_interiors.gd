extends Bench
## Compare the same details at paw height and at their working height.
## --auto=t_interiors --mods=core,gen,house,props --hours=10,19 --pass=after
## --views=oak,sofa selects shots. --measure also samples the two wide views.
## --geometry reports batched shadow costs and the largest visible meshes.

const VIEWS := {
	"living": [Vector3(-3.55, 0.41, -0.38), Vector3(-2.28, 0.67, 3.55), 64.0],
	"sofa": [Vector3(-2.93, 0.36, 1.32), Vector3(-1.30, 0.54, 2.45), 53.0],
	"blanket": [Vector3(-2.72, 0.46, 2.09), Vector3(-2.20, 0.44, 2.52), 50.0],
	"chair": [Vector3(-5.48, 0.47, 3.07), Vector3(-4.70, 0.58, 2.15), 56.0],
	"fireplace": [Vector3(-4.61, 0.3, 3.48), Vector3(-6.04, 0.78, 3.14), 64.0],
	"grate": [Vector3(-5.28, 0.213, 3.25), Vector3(-6.18, 0.295, 3.14), 56.0],
	"mantel": [Vector3(-5.05, 1.105, 3.54), Vector3(-5.972, 1.132, 3.13), 45.0],
	"irons": [Vector3(-5.39, 0.294, 2.825), Vector3(-5.982, 0.374, 2.555), 61.0],
	"birch": [Vector3(-5.49, 0.564, 3.5), Vector3(-5.966, 0.29, 3.725), 45.0],
	"coffee": [Vector3(-2.61, 0.30, 0.73), Vector3(-1.52, 0.34, 1.21), 51.0],
	"radiator": [Vector3(-5.55, 0.28, 1.26), Vector3(-6.53, 0.30, 0.83), 56.0],
	"window": [Vector3(-1.44, 0.85, 3.93), Vector3(-1.50, 1.08, 5.05), 58.0],
	"casement": [Vector3(-1.22, 1.00, 4.44), Vector3(-1.60, 1.06, 5.15), 51.0],
	"feeder": [Vector3(-1.83, 1.13, 4.85), Vector3(-1.90, 1.07, 8.60), 23.0],
	"garden": [Vector3(-1.13, 1.04, 4.72), Vector3(0.23, 0.23, 6.43), 49.0],
	"hedge": [Vector3(3.45, 0.65, 8.85), Vector3(3.15, 0.12, 6.45), 43.0],
	"bush": [Vector3(9.87, -0.083, 1.05), Vector3(8.1, 0.12, 0.6), 44.0],
	"berries": [Vector3(-4.44, 0.635, 13.21), Vector3(-4.8, 0.3, 14.4), 36.0],
	"holly": [Vector3(0.88, 0.25, 7.16), Vector3(0.38, 0.085, 6.72), 44.0],
	"fir": [Vector3(-1.90, 1.28, 4.89), Vector3(-7.60, 1.86, 19.50), 19.0],
	"eastfir": [Vector3(7.4, 1.32, 6.49), Vector3(11.6, 1.60, 8.6), 54.0],
	"spruce": [Vector3(-9.0, 1.2, 10.5), Vector3(-11.4, 1.45, 13.4), 52.0],
	"needles": [Vector3(12.86, 1.52, 9.65), Vector3(11.66, 1.29, 8.93), 39.0],
	"firfoot": [Vector3(9.21, -0.035, 7.02), Vector3(11.60, 0.40, 8.6), 47.0],
	"bark": [Vector3(-6.99, 1.05, -0.96), Vector3(-10.4, 1.42, -1.6), 42.0],
	"roots": [Vector3(-9.10, -0.04, -1.12), Vector3(-10.4, -0.21, -1.6), 43.0],
	"fence": [Vector3(-10.55, 0.79, 3.4), Vector3(-13, 0.23, 4.9), 39.0],
	"post": [Vector3(-11.95, -0.08, 4.72), Vector3(-13, -0.22, 5.12), 42.0],
	"caps": [Vector3(-12.32, 0.83, 4.69), Vector3(-13, 0.54, 5.03), 32.0],
	"corner": [Vector3(10.3, 1.14, 12.4), Vector3(13.5, 0.31, 15.5), 43.0],
	"bough": [Vector3(2.3, 1.55, 8.1), Vector3(2.9, 2.2, 11.8), 46.0],
	"street": [Vector3(-1.82, 1.21, 4.87), Vector3(-15.0, 3.2, 34.0), 19.0],
	"gables": [Vector3(-1.88, 1.37, 4.86), Vector3(9.0, 3.4, 38.0), 17.0],
	"clapboard": [Vector3(-3.8, 2.15, 19.0), Vector3(-10.8, 3.2, 31.8), 42.0],
	"brick": [Vector3(5.6, 1.75, 23.6), Vector3(7.4, 3.28, 36.5), 45.0],
	"gate": [Vector3(-13.98, 2.25, 19.69), Vector3(-16.53, 1.60, 28.57), 46.0],
	"stoop": [Vector3(8.08, 2.15, 23.53), Vector3(8.47, 1.60, 32.18), 46.0],
	"blue": [Vector3(16.17, 2.15, 34.94), Vector3(22.45, 1.60, 29.36), 46.0],
	"bend": [Vector3(-18.2, 2.15, 16.9), Vector3(-24.81, 1.60, 12.84), 46.0],
	"east": [Vector3(16.08, 2.15, 0.48), Vector3(24.38, 1.60, -4.03), 46.0],
	"north": [Vector3(-7.13, 2.15, -17.12), Vector3(-3.38, 1.60, -25.37), 46.0],
	"seat": [Vector3(-1.79, 0.275, 3.17), Vector3(-1.60, 0.31, 4.53), 63.0],
	"pull": [Vector3(-1.75, 0.315, 3.78), Vector3(-1.975, 0.232, 4.205), 43.0],
	"tufts": [Vector3(-1.94, 0.79, 4.12), Vector3(-1.82, 0.42, 4.74), 43.0],
	"piano": [Vector3(-4.89, 0.30, 0.76), Vector3(-5.79, 0.535, -0.445), 60.0],
	"keys": [Vector3(-5.48, 0.924, 0.02), Vector3(-5.87, 0.775, -0.49), 42.0],
	"pedals": [Vector3(-5.50, 0.145, -0.10), Vector3(-5.84, 0.115, -0.568), 43.0],
	"stool": [Vector3(-5.33, 0.73, 0.58), Vector3(-5.83, 0.45, 0.06), 43.0],
	"media": [Vector3(-1.74, 0.24, 0.64), Vector3(-1.07, 0.36, -0.33), 51.0],
	"console": [Vector3(-1.18, 0.258, 0.12), Vector3(-1.40, 0.333, -0.324), 46.0],
	"stereo": [Vector3(-0.95, 0.35, 0.70), Vector3(-0.035, 0.445, 0.18), 55.0],
	"sleeves": [Vector3(-0.49, 0.343, 0.14), Vector3(-0.048, 0.343, 0.39), 43.0],
	"dial": [Vector3(-0.55, 0.56, 0.56), Vector3(-0.048, 0.598, 0.380), 40.0],
	"tablelamp": [Vector3(-0.365, 0.91, 0.015), Vector3(0.17, 0.944, -0.20), 57.0],
	"collar": [Vector3(-0.22, 0.785, -0.115), Vector3(0.17, 0.994, -0.20), 46.0],
	"standing": [Vector3(-5.05, 1.135, 1.115), Vector3(-4.52, 1.426, 1.50), 50.0],
	"lampfoot": [Vector3(-4.91, 0.206, 1.18), Vector3(-4.52, 0.106, 1.47), 43.0],
	"toybin": [Vector3(-2.94, 0.205, 2.43), Vector3(-2.6, 0.099, 2.86), 36.0],
	"lining": [Vector3(-2.76, 0.545, 3.075), Vector3(-2.6, 0.075, 2.86), 44.0],
	"loops": [Vector3(-2.99, 0.205, 2.705), Vector3(-2.75, 0.144, 2.86), 36.0],
	"coil": [Vector3(-2.645, 0.066, 2.446), Vector3(-2.595, 0.083, 2.718), 31.0],
	"chain": [Vector3(-4.85, 1.243, 1.43), Vector3(-4.54, 1.307, 1.50), 38.0],
	"speaker": [Vector3(-1.50, 0.82, 0.01), Vector3(-1.799, 0.633, -0.42), 41.0],
	"fern": [Vector3(-5.99, 0.31, 0.54), Vector3(-6.33, 0.49, -0.06), 61.0],
	"fronds": [Vector3(-5.91, 0.98, 0.34), Vector3(-6.33, 0.718, -0.06), 52.0],
	"books": [Vector3(4.64, 0.335, -3.43), Vector3(3.23, 0.89, -4.11), 69.0],
	"rowan": [Vector3(3.90, 1.68, -4.22), Vector3(3.03, 1.709, -4.38), 25.0],
	"supplies": [Vector3(4.49, 0.28, -2.68), Vector3(3.52, 0.563, -3.005), 54.0],
	"printer": [Vector3(4.12, 0.86, -2.84), Vector3(3.48, 0.715, -2.99), 44.0],
	"portrait": [Vector3(-0.36, 1.53, 3.20), Vector3(0.32, 1.60, 3.26), 47.0],
	"birches": [Vector3(-1.18, 1.54, 0.38), Vector3(-1.05, 1.80, -0.925), 36.0],
	"gallery": [Vector3(-0.72, 1.405, -2.12), Vector3(-0.72, 1.403, -1.11), 43.0],
	"village": [Vector3(-0.72, 1.406, -1.69), Vector3(-0.72, 1.406, -1.11), 47.0],
	"lake": [Vector3(4.64, 1.43, 0.08), Vector3(4.64, 1.665, -0.925), 42.0],
	"sunset": [Vector3(4.91, 1.51, -0.20), Vector3(5.03, 1.685, -0.925), 46.0],
	"calendar": [Vector3(-2.12, 1.35, -2.015), Vector3(-1.99, 1.34, -2.625), 39.0],
	"recipe": [Vector3(-2.80, 0.81, -3.106), Vector3(-2.34, 0.805, -3.106), 27.0],
	"bedroom": [Vector3(4.35, 0.31, 3.85), Vector3(4.60, 0.80, 5.10), 58.0],
	"oak": [Vector3(-3.42, 0.27, 1.45), Vector3(-3.59, 0.04, 3.30), 53.0],
	"hall": [Vector3(1.31, 0.31, 1.47), Vector3(1.23, 0.46, -2.35), 62.0],
	"pegs": [Vector3(0.68, 0.32, 2.57), Vector3(2.09, 0.98, 2.08), 63.0],
	"coats": [Vector3(0.925, 1.23, 2.1), Vector3(2.13, 1.2, 2.1), 57.0],
	"hooks": [Vector3(1.28, 1.51, 1.8), Vector3(2.21, 1.73, 2.05), 32.0],
	"satchel": [Vector3(1.33, 1.01, 2.85), Vector3(2.07, 1.17, 2.39), 37.0],
	"scarf": [Vector3(1.46, 0.35, 1.57), Vector3(1.96, 0.5, 2), 44.0],
	"trim": [Vector3(1.40, 0.30, -0.36), Vector3(2.34, 0.45, 0.10), 54.0],
	"kitchen": [Vector3(-3.86, 0.36, -2.60), Vector3(-4.15, 0.78, -4.60), 63.0],
	"shade": [Vector3(-4.62, 1.735, -4.30), Vector3(-5.01, 2.021, -5.047), 29.0],
	"blinds": [Vector3(-4.30, 0.28, -3.35), Vector3(-4.20, 1.61, -5.02), 65.0],
	"west": [Vector3(-5.53, 1.69, -2.78), Vector3(-6.662, 2.075, -2.80), 43.0],
	"dishwasher": [Vector3(-4.688, 0.26, -3.46), Vector3(-4.995, 0.514, -4.421), 51.0],
	"cycles": [Vector3(-4.995, 0.797, -3.865), Vector3(-4.995, 0.803, -4.418), 37.0],
	"rack": [Vector3(-4.84, 0.405, -3.50), Vector3(-4.995, 0.448, -4.65), 48.0],
	"tines": [Vector3(-4.85, 0.374, -4.105), Vector3(-5.028, 0.304, -4.737), 39.0],
	"stove": [Vector3(-4.94, 0.281, -3.764), Vector3(-5.995, 0.538, -4.005), 53.0],
	"knobs": [Vector3(-5.365, 0.787, -3.973), Vector3(-5.998, 0.839, -4.005), 34.0],
	"hob": [Vector3(-5.84, 1.65, -3.86), Vector3(-6.28, 0.947, -4.005), 43.0],
	"burner": [Vector3(-5.94, 1.048, -4.02), Vector3(-6.17, 0.932, -4.15), 31.0],
	"kettle": [Vector3(-5.98, 1.21, -4.00), Vector3(-6.430, 1.063, -4.146), 34.0],
	"espresso": [Vector3(-2.68, 1.185, -4.145), Vector3(-2.854, 1.082, -4.72), 40.0],
	"knives": [Vector3(-2.57, 1.04, -4.46), Vector3(-2.545, 1.039, -4.85), 40.0],
	"slots": [Vector3(-2.645, 1.315, -4.575), Vector3(-2.545, 1.09, -4.852), 25.0],
	"boards": [Vector3(-3.296, 1.232, -4.554), Vector3(-3.223, 1.121, -4.92), 64.0],
	"paddle": [Vector3(-3.292, 1.372, -4.715), Vector3(-3.199, 1.292, -4.954), 31.0],
	"gauge": [Vector3(-2.835, 1.186, -4.29), Vector3(-2.855, 1.202, -4.665), 23.0],
	"grouphead": [Vector3(-2.84, 1.028, -4.315), Vector3(-2.846, 1.064, -4.707), 35.0],
	"breakfast": [Vector3(-3.22, 0.355, -3.5), Vector3(-2.82, 1.075, -4.7), 29.0],
	"whistle": [Vector3(-6.12, 1.205, -4.430), Vector3(-6.403, 1.076, -4.18), 26.0],
	"handle": [Vector3(-6.205, 1.400, -4.05), Vector3(-6.434, 1.104, -4.135), 31.0],
	"spout": [Vector3(-5.70, 1.015, -4.52), Vector3(-6.43, 1.050, -4.15), 23.0],
	"oven": [Vector3(-5.175, 0.53, -3.89), Vector3(-6.23, 0.474, -4.005), 40.0],
	"apron": [Vector3(-3.72, 0.48, -3.38), Vector3(-4.25, 0.65, -4.42), 58.0],
	"table": [Vector3(-3.70, 0.42, -3.60), Vector3(-6.20, 0.72, -2.00), 60.0],
	"tile": [Vector3(-3.08, 0.25, -3.20), Vector3(-4.01, 0.02, -3.62), 47.0],
	"fridge": [Vector3(-3.02, 0.32, -2.70), Vector3(-2.32, 0.52, -2.95), 59.0],
	"sink": [Vector3(-4.76, 1.24, -4.25), Vector3(-4.18, 0.96, -4.74), 54.0],
	"bed": [Vector3(4.59, 0.38, 3.40), Vector3(4.58, 0.59, 0.10), 60.0],
	"hem": [Vector3(3.43, 0.32, 2.38), Vector3(4.67, 0.50, 0.41), 63.0],
	"duvet": [Vector3(5.74, 1.06, 1.68), Vector3(4.53, 0.62, -0.12), 54.0],
	"office": [Vector3(6.20, 0.35, -2.40), Vector3(3.40, 0.70, -4.60), 64.0],
	"desk": [Vector3(5.59, 1.07, -3.99), Vector3(5.00, 0.92, -4.625), 60.0],
	"cables": [Vector3(4.81, 0.29, -3.20), Vector3(4.90, 0.58, -4.70), 60.0],
	"bath": [Vector3(2.05, 0.31, -3.01), Vector3(0.85, 0.42, -4.06), 60.0],
	"feet": [Vector3(1.45, 0.18, -3.42), Vector3(1.07, 0.13, -3.59), 48.0],
	"basin": [Vector3(1.62, 1.12, -4.01), Vector3(2.58, 0.79, -4.43), 53.0],
	"cattree": [Vector3(-4.99, 0.385, 1.425), Vector3(-6.24, 0.675, 2), 69.0],
	"den": [Vector3(-5.49, 0.19, 1.81), Vector3(-6.105, 0.237, 2), 47.0],
	"sisal": [Vector3(-5.68, 0.705, 2.32), Vector3(-6.24, 0.79, 2.105), 49.0],
	"perch": [Vector3(-5.64, 1.85, 2.28), Vector3(-6.24, 1.467, 2), 45.0],
	"catbed": [Vector3(-5.17, 0.328, 0.695), Vector3(-5.86, 0.083, 0.9), 44.0],
	"pillow": [Vector3(-5.63, 0.55, 1.12), Vector3(-5.86, 0.074, 0.9), 54.0],
	"drainer": [Vector3(-3.636, 1.02, -4.194), Vector3(-3.53, 1.035, -4.724), 41.0],
	"plates": [Vector3(-3.262, 1.32, -4.445), Vector3(-3.495, 1.009, -4.738), 37.0],
	"cutlery": [Vector3(-3.878, 1.191, -4.468), Vector3(-3.67, 0.984, -4.738), 31.0],
	"roll": [Vector3(-3.227, 1.083, -4.428), Vector3(-3.15, 1.069, -4.775), 55.0],
	"spindle": [Vector3(-3.245, 1.35, -4.586), Vector3(-3.15, 1.184, -4.775), 36.0],
	"threshold": [Vector3(1.62, 0.3, -4.34), Vector3(1.82, 0.34, -2.47), 65.0],
	"porcelain": [Vector3(1.67, 0.32, -2.77), Vector3(2.46, 0.39, -3.56), 47.0],
	"fittings": [Vector3(1.87, 0.88, -3.87), Vector3(2.53, 0.56, -3.57), 42.0],
	"cistern": [Vector3(2.03, 0.535, -3.195), Vector3(2.65, 0.55, -3.55), 53.0],
	"tissue": [Vector3(2.3, 0.65, -3.02), Vector3(2.708, 0.565, -3.16), 50.0],
	"bowl": [Vector3(1.994, 1.061, -3.29), Vector3(2.478, 0.49, -3.595), 54.0],
	"lever": [Vector3(2.337, 0.865, -3.958), Vector3(2.628, 0.687, -3.725), 38.0],
	"folios": [Vector3(-5.04, 0.428, 4.13), Vector3(-6.35, 1.12, 4.43), 76.0],
	"spines": [Vector3(-5.906, 0.25, 4.024), Vector3(-6.33, 0.235, 4.108), 46.0],
	"pile": [Vector3(-5.91, 1.319, 4.22), Vector3(-6.34, 1.215, 4.395), 43.0],
	"lid": [Vector3(-5.72, 0.823, -0.178), Vector3(-5.84, 0.866, -0.544), 37.0],
	"bench": [Vector3(1.18, 0.21, 2.47), Vector3(2.13, 0.26, 2.09), 48.0],
	"boots": [Vector3(1.65, 0.26, 1.53), Vector3(2.14, 0.22, 1.74), 43.0],
	"sneakers": [Vector3(1.7, 0.18, 2.41), Vector3(2.11, 0.115, 2.26), 32.0],
	"oxfords": [Vector3(1.76, 0.468, 2.44), Vector3(2.12, 0.342, 2.32), 32.0],
	"slats": [Vector3(1.7, 0.255, 2.97), Vector3(2.16, 0.25, 2.54), 47.0],
	"faucet": [Vector3(-4.23, 1.19, -4.12), Vector3(-4.18, 1.021, -4.834), 52.0],
	"stone": [Vector3(-3.67, 1.26, -4.167), Vector3(-3.4, 0.975, -4.734), 45.0],
	"appliances": [Vector3(-2.85, 1.21, -4.196), Vector3(-2.753, 1.042, -4.792), 46.0],
	"plinth": [Vector3(-3.38, 0.28, -3.4), Vector3(-3.85, 0.9, -4.715), 57.0],
	"outlet": [Vector3(-2.4, 1.218, -4.615), Vector3(-2.421, 1.078, -4.953), 35.0],
	"lead": [Vector3(-2.14, 1.315, -4.58), Vector3(-2.362, 0.989, -4.808), 42.0],
	"scour": [Vector3(-4.31, 1.175, -4.695), Vector3(-4.486, 1.094, -4.949), 34.0],
	"suds": [Vector3(-3.888, 1.057, -4.624), Vector3(-3.883, 1.025, -4.937), 40.0],
	"wires": [Vector3(-2.195, 1.195, -4.62), Vector3(-2.397, 1.025, -4.906), 32.0],
	"crock": [Vector3(-5.834, 1.306, -4.15), Vector3(-6.248, 1.04, -4.815), 37.0],
	"snags": [Vector3(-0.026, 0.318, 1.705), Vector3(-0.158, 0.359, 2.061), 49.0],
	"rail": [Vector3(-0.725, 0.105, 1.617), Vector3(-0.329, 0.173, 2.171), 41.0],
	"velvet": [Vector3(-1.52, 0.786, 1.705), Vector3(-1.2, 0.609, 2.514), 47.0],
	"studs": [Vector3(-5.669, 0.282, 2.296), Vector3(-5.186, 0.353, 2.17), 46.0],
	"hide": [Vector3(-4.98, 0.813, 2.48), Vector3(-4.508, 0.645, 2.009), 44.0],
	"wool": [Vector3(1.57, 1.51, 1.48), Vector3(2.14, 1.625, 1.76), 32.0],
	"lapel": [Vector3(1.57, 1.75, 2.49), Vector3(2.135, 1.575, 2.3), 34.0],
	"cuffs": [Vector3(1.54, 0.86, 1.83), Vector3(2.1, 1.125, 2.145), 40.0],
	"clasp": [Vector3(1.42, 1.39, 2.86), Vector3(2.005, 1.228, 2.56), 33.0],
	"hems": [Vector3(1.58, 0.37, 2.66), Vector3(2.09, 1.25, 2.12), 57.0],
	"bar": [Vector3(-4.455, 0.24, -2.06), Vector3(-4.46, 0.493, -1.1), 58.0],
	"recipes": [Vector3(-4.25, 0.734, -1.484), Vector3(-4.105, 0.852, -1.112), 40.0],
	"bowls": [Vector3(-4.435, 0.33, -1.463), Vector3(-4.445, 0.336, -1.026), 68.0],
	"pantry": [Vector3(-6.164, 0.216, -1.971), Vector3(-6.136, 0.226, -1.218), 42.0],
	"cookbooks": [Vector3(-5.736, 1.012, -1.76), Vector3(-5.937, 0.958, -1.326), 38.0],
	"radio": [Vector3(-6.117, 1.368, -2.085), Vector3(-6.134, 1.335, -1.232), 36.0],
	"tuner": [Vector3(-6.243, 1.324, -1.515), Vector3(-6.343, 1.299, -1.254), 33.0],
	"aerial": [Vector3(-6.47, 1.53, -1.443), Vector3(-6.38, 1.365, -1.216), 37.0],
	"shelving": [Vector3(-6.205, 0.214, -1.935), Vector3(-6.154, 0.81, -1.235), 80.0],
	"carafe": [Vector3(-5.965, 1.48, -1.696), Vector3(-5.852, 1.323, -1.25), 38.0],
	"onions": [Vector3(-6.155, 0.419, -1.855), Vector3(-6.135, 0.214, -1.229), 44.0],
	"underlay": [Vector3(-1.744, 0.092, 1.953), Vector3(-1.11, 0.136, 2.598), 59.0],
	"buttons": [Vector3(-0.896, 0.923, 1.697), Vector3(-0.78, 0.583, 2.47), 40.0],
	"twill": [Vector3(1.683, 1.38, 2.019), Vector3(2.144, 1.336, 1.905), 30.0],
	"monstera": [Vector3(-3.49, 0.315, 3.56), Vector3(-2.92, 0.66, 4.62), 67.0],
	"planter": [Vector3(-3.227, 0.165, 4.138), Vector3(-2.92, 0.165, 4.66), 42.0],
	"loam": [Vector3(-3.284, 0.535, 4.432), Vector3(-2.93, 0.302, 4.65), 44.0],
	"lobes": [Vector3(-3.315, 1.27, 3.664), Vector3(-2.986, 1.021, 4.319), 46.0],
	"veins": [Vector3(-2.67, 0.455, 4.175), Vector3(-2.902, 0.935, 4.341), 61.0],
	"pothos": [Vector3(-0.906, 0.935, 0.589), Vector3(0.083, 1.274, 0.424), 56.0],
	"tendrils": [Vector3(-0.52, 0.8, 0.62), Vector3(0.08, 1.04, 0.45), 42.0],
	"sprigs": [Vector3(-0.163, 1.741, 0.554), Vector3(0.204, 1.601, 0.422), 41.0],
	"fernware": [Vector3(-5.841, 0.647, -0.155), Vector3(-6.33, 0.589, -0.06), 42.0],
	"entry": [Vector3(1.68, 0.27, 3.292), Vector3(0.61, 0.56, 3.804), 61.0],
	"letterbox": [Vector3(1.347, 0.726, 3.705), Vector3(0.655, 0.704, 3.797), 48.0],
	"handlebar": [Vector3(1.088, 0.65, 3.91), Vector3(0.767, 0.704, 3.821), 31.0],
	"drawer": [Vector3(1.143, 1.165, 3.666), Vector3(0.815, 0.702, 3.784), 42.0],
	"keyring": [Vector3(0.75, 1.044, 3.791), Vector3(0.658, 0.803, 3.76), 36.0],
	"foxes": [Vector3(1.024, 0.199, 3.366), Vector3(0.614, 0.263, 3.504), 44.0],
	"ferrules": [Vector3(1.138, 0.089, 4.433), Vector3(0.72, 0.139, 4.24), 39.0],
	"mirror": [Vector3(1.455, 1.289, 3.581), Vector3(0.5, 1.422, 3.79), 52.0],
	"trunk": [Vector3(-0.426, 0.245, -2.152), Vector3(-0.722, 0.318, -1.23), 52.0],
	"escutcheon": [Vector3(-0.938, 0.407, -1.678), Vector3(-0.741, 0.429, -1.356), 38.0],
	"hinges": [Vector3(-1.118, 0.819, -1.259), Vector3(-0.938, 0.529, -1.122), 37.0],
	"trunkfoot": [Vector3(-1.206, 0.117, -1.576), Vector3(-0.985, 0.148, -1.302), 42.0],
	"spindles": [Vector3(-4.344, 0.435, -3.235), Vector3(-4.979, 0.477, -2.7), 62.0],
	"tenons": [Vector3(-4.84, 0.18, -3.24), Vector3(-4.99, 0.365, -2.72), 55.0],
	"seatpad": [Vector3(-5.93, 0.73, -1.68), Vector3(-5.72, 0.479, -1.99), 54.0],
	"ribbon": [Vector3(-5.31, 0.415, -1.563), Vector3(-5.517, 0.432, -1.906), 44.0],
	"pedestal": [Vector3(-5.34, 0.14, -3.17), Vector3(-5.8, 0.146, -2.8), 54.0],
	"battens": [Vector3(-5.49, 0.35, -3.2), Vector3(-5.8, 0.671, -2.8), 62.0],
	"stools": [Vector3(-4.48, 0.413, -2.065), Vector3(-4.17, 0.654, -1.66), 58.0],
	"footrest": [Vector3(-4.13, 0.104, -2.203), Vector3(-4.17, 0.287, -1.657), 49.0],
	"oakrim": [Vector3(-5.384, 0.838, -3.459), Vector3(-5.585, 0.709, -3.143), 43.0],
	"lampstand": [Vector3(1.213, 0.939, 4.288), Vector3(0.615, 0.975, 4.157), 45.0],
	"socket": [Vector3(1.07, 0.52, 4.595), Vector3(0.523, 0.483, 4.24), 63.0],
	"binding": [Vector3(0.913, 0.831, 4.099), Vector3(0.622, 1.048, 4.157), 41.0],
	"bookledge": [Vector3(-0.286, 1.518, -0.093), Vector3(0.237, 1.587, -0.017), 44.0],
	"finial": [Vector3(0.783, 1.389, 4.277), Vector3(0.599, 1.086, 4.136), 47.0],
	"cord": [Vector3(0.971, 0.347, 4.232), Vector3(0.495, 0.363, 4.11), 47.0],
	"memento": [Vector3(-0.87, 0.721, -1.796), Vector3(-0.702, 0.585, -1.201), 45.0],
	"knot": [Vector3(-5.309, 0.573, -1.75), Vector3(-5.514, 0.471, -1.968), 33.0],
	"tuft": [Vector3(-5.44, 0.81, -2.32), Vector3(-5.729, 0.48, -2.102), 48.0],
	"crest": [Vector3(-4.545, 0.777, -3.013), Vector3(-4.791, 0.794, -2.805), 53.0],
	"nightstand": [Vector3(3.16, 0.24, 0.31), Vector3(3.4, 0.31, -0.41), 53.0],
	"bedpull": [Vector3(3.215, 0.421, 0.047), Vector3(3.398, 0.455, -0.339), 35.0],
	"bedbooks": [Vector3(3.632, 0.219, -0.04), Vector3(3.38, 0.225, -0.517), 38.0],
	"painted": [Vector3(6.27, 0.21, 0.33), Vector3(5.99, 0.29, -0.42), 50.0],
	"paintwear": [Vector3(5.725, 0.475, 0.018), Vector3(5.91, 0.477, -0.318), 37.0],
	"bedside": [Vector3(3.093, 0.7, -0.032), Vector3(3.361, 0.738, -0.609), 45.0],
	"blueglaze": [Vector3(3.08, 0.624, -0.444), Vector3(3.363, 0.647, -0.615), 41.0],
	"harp": [Vector3(3.146, 0.623, -0.424), Vector3(3.361, 0.819, -0.614), 42.0],
	"reading": [Vector3(6.38, 0.656, 0.003), Vector3(6.05, 0.697, -0.592), 42.0],
	"bedplug": [Vector3(3.365, 0.293, -0.357), Vector3(3.593, 0.283, -0.92), 30.0],
	"dresser": [Vector3(3.676, 0.34, 3.57), Vector3(3.126, 0.51, 4.43), 63.0],
	"drops": [Vector3(3.096, 0.809, 3.961), Vector3(2.87, 0.641, 4.36), 32.0],
	"bedfoot": [Vector3(3.798, 0.093, 4.1), Vector3(3.575, 0.141, 4.48), 44.0],
	"dovetail": [Vector3(3.922, 1.197, 3.72), Vector3(3.372, 0.807, 4.193), 45.0],
	"walnutglass": [Vector3(3.58, 1.371, 3.918), Vector3(3.132, 1.337, 4.903), 50.0],
	"vanitytop": [Vector3(3.034, 1.126, 4.135), Vector3(2.929, 1.013, 4.754), 37.0],
	"deskfront": [Vector3(4.034, 0.287, -3.547), Vector3(4.355, 0.402, -4.232), 58.0],
	"deskpull": [Vector3(4.57, 0.55, -3.98), Vector3(4.35, 0.427, -4.224), 37.0],
	"stationery": [Vector3(3.933, 1.066, -3.61), Vector3(4.33, 0.587, -4.086), 45.0],
	"kneehole": [Vector3(4.854, 0.193, -4.21), Vector3(5.592, 0.552, -4.451), 53.0],
	"deskfoot": [Vector3(5.92, 0.092, -3.84), Vector3(5.63, 0.075, -4.26), 37.0],
	"swivel": [Vector3(4.157, 0.463, -4.081), Vector3(5.09, 0.455, -3.826), 66.0],
	"castor": [Vector3(5.53, 0.076, -3.45), Vector3(5.38, 0.069, -3.81), 37.0],
	"lift": [Vector3(5.68, 0.17, -3.97), Vector3(5.19, 0.351, -3.84), 47.0],
	"cardigan": [Vector3(5.56, 0.82, -3.08), Vector3(5.05, 0.719, -3.6), 45.0],
	"seating": [Vector3(4.71, 0.833, -4.095), Vector3(5.06, 0.537, -3.791), 57.0],
	"armrest": [Vector3(5.781, 0.718, -3.731), Vector3(5.36, 0.64, -3.811), 44.0],
	"vanity": [Vector3(1.47, 0.26, -4.27), Vector3(2.38, 0.487, -4.43), 58.0],
	"pivot": [Vector3(2.08, 0.45, -3.89), Vector3(2.362, 0.703, -4.095), 38.0],
	"plumbing": [Vector3(1.883, 0.457, -4.376), Vector3(2.594, 0.444, -4.43), 60.0],
	"mixer": [Vector3(2.32, 1.13, -4.27), Vector3(2.735, 0.947, -4.43), 44.0],
	"drain": [Vector3(2.415, 1.025, -4.495), Vector3(2.555, 0.703, -4.43), 44.0],
	"lookingglass": [Vector3(1.59, 1.48, -4.21), Vector3(2.74, 1.59, -4.43), 55.0],
	"opal": [Vector3(2.286, 1.952, -4.172), Vector3(2.69, 2.055, -4.316), 43.0],
	"towelbar": [Vector3(1.18, 0.86, -2.63), Vector3(0.555, 0.95, -2.79), 57.0],
	"terry": [Vector3(0.821, 1.253, -2.93), Vector3(0.565, 1.112, -2.94), 45.0],
	"selvedge": [Vector3(0.909, 0.767, -2.886), Vector3(0.566, 0.762, -2.787), 35.0],
	"headset": [Vector3(6.04, 0.533, -4.17), Vector3(5.728, 0.619, -4.42), 43.0],
	"postcard": [Vector3(4.58, 0.849, 4.514), Vector3(4.95, 0.706, 5.022), 45.0],
	"afterdark": [Vector3(4.426, 1.063, 1.433), Vector3(4.689, 0.72, -0.5), 45.0],
	"dogear": [Vector3(5.956, 0.289, -0.01), Vector3(5.98, 0.306, -0.477), 39.0],
	"bobbin": [Vector3(5.813, 0.613, -0.287), Vector3(6.05, 0.629, -0.579), 31.0],
	"clip": [Vector3(2.278, 0.515, -4.625), Vector3(2.64, 0.567, -4.35), 43.0],
	"bracket": [Vector3(0.859, 1.213, -3.171), Vector3(0.526, 1.148, -3.062), 35.0],
	"linenpress": [Vector3(4.68, 0.34, 2.4), Vector3(3.05, 1, 2.59), 66.0],
	"wardpull": [Vector3(3.809, 1.231, 2.873), Vector3(3.233, 1.128, 2.571), 43.0],
	"cornice": [Vector3(3.65, 1.84, 1.585), Vector3(3.058, 2.116, 1.836), 37.0],
	"wardfeet": [Vector3(3.69, 0.095, 3.03), Vector3(3, 0.13, 3.29), 36.0],
	"knuckle": [Vector3(3.39, 0.465, 1.859), Vector3(3.102, 0.391, 1.728), 31.0],
	"wardrobe": [Vector3(4.342, 0.938, 2.488), Vector3(2.77, 1.06, 2.54), 65.0],
	"shirts": [Vector3(3.79, 1.28, 2.32), Vector3(2.84, 1.23, 2.57), 52.0],
	"hanger": [Vector3(3.31, 1.6, 2.28), Vector3(2.78, 1.69, 2.64), 38.0],
	"hatboxes": [Vector3(3.88, 2.42, 2.97), Vector3(2.8, 2.3, 2.65), 39.0],
	"valet": [Vector3(5.42, 0.37, 3.24), Vector3(5.94, 0.55, 4), 55.0],
	"denim": [Vector3(5.8, 0.41, 3.48), Vector3(5.98, 0.42, 3.82), 45.0],
	"jumper": [Vector3(5.45, 1.06, 3.72), Vector3(5.89, 0.79, 4.15), 50.0],
	"screen": [Vector3(4.79, 1.088, -4.099), Vector3(5.04, 1.142, -4.734), 47.0],
	"webcam": [Vector3(5.117, 1.394, -4.621), Vector3(5.04, 1.364, -4.735), 38.0],
	"underlip": [Vector3(5.371, 0.91, -4.55), Vector3(5.211, 1.003, -4.737), 41.0],
	"monitorarm": [Vector3(5.35, 1.26, -4.978), Vector3(5.135, 1.175, -4.823), 49.0],
	"clamp": [Vector3(5.354, 0.828, -4.933), Vector3(5.15, 0.78, -4.88), 42.0],
	"dock": [Vector3(4.98, 0.827, -4.564), Vector3(5.09, 0.77, -4.74), 41.0],
	"typeface": [Vector3(4.903, 0.956, -4.084), Vector3(5.01, 0.77, -4.325), 47.0],
	"pointer": [Vector3(5.438, 0.864, -4.205), Vector3(5.32, 0.78, -4.33), 40.0],
	"laptop": [Vector3(4.57, 0.92, -4.31), Vector3(4.34, 0.797, -4.539), 52.0],
	"anglepoise": [Vector3(5.725, 0.964, -4.136), Vector3(5.505, 0.985, -4.783), 50.0],
	"reflector": [Vector3(5.37, 0.939, -4.651), Vector3(5.435, 1.15, -4.78), 40.0],
	"switchgear": [Vector3(5.41, 0.839, -4.61), Vector3(5.508, 0.79, -4.76), 38.0],
	"pivotarm": [Vector3(5.672, 1.059, -4.633), Vector3(5.577, 1.015, -4.78), 44.0],
	"utility": [Vector3(-0.158, 0.299, -3.192), Vector3(-0.366, 0.722, -4.586), 68.0],
	"laundry": [Vector3(-0.51, 0.28, -3.58), Vector3(-0.3, 0.42, -4.48), 54.0],
	"washer": [Vector3(-0.31, 0.26, -3.99), Vector3(-0.49, 0.42, -4.455), 53.0],
	"dryer": [Vector3(0.235, 0.53, -4.01), Vector3(0.02, 0.42, -4.455), 52.0],
	"programme": [Vector3(-0.46, 0.716, -4.16), Vector3(-0.66, 0.758, -4.46), 36.0],
	"timedry": [Vector3(0.068, 0.805, -4.142), Vector3(-0.005, 0.76, -4.46), 37.0],
	"service": [Vector3(-0.68, 0.095, -4.143), Vector3(-0.425, 0.107, -4.475), 42.0],
	"drum": [Vector3(-0.386, 0.403, -4.04), Vector3(-0.49, 0.438, -4.72), 54.0],
	"doorpin": [Vector3(-0.5, 0.46, -4.28), Vector3(-0.655, 0.43, -4.455), 37.0],
	"tumble": [Vector3(0.111, 0.441, -4.155), Vector3(0.02, 0.426, -4.73), 58.0],
	"airing": [Vector3(-0.46, 1.89, -3.465), Vector3(-0.18, 2.19, -4.08), 51.0],
	"airpeg": [Vector3(-0.45, 2.452, -3.884), Vector3(-0.55, 2.355, -4.08), 42.0],
	"socks": [Vector3(-0.33, 2.55, -3.97), Vector3(-0.412, 2.349, -4.31), 43.0],
	"sorting": [Vector3(-0.094, 1.115, -3.643), Vector3(-0.35, 1.05, -4.622), 49.0],
	"hamper": [Vector3(-0.151, 1.054, -4.024), Vector3(-0.57, 1.045, -4.664), 45.0],
	"braid": [Vector3(-0.06, 1.17, -4.529), Vector3(-0.296, 1.095, -4.654), 39.0],
	"osier": [Vector3(-0.812, 0.984, -4.254), Vector3(-0.67, 0.998, -4.491), 38.0],
	"washcloth": [Vector3(-0.28, 1.41, -4.23), Vector3(-0.57, 1.017, -4.664), 45.0],
	"sundries": [Vector3(-0.513, 1.462, -3.943), Vector3(-0.323, 1.67, -4.84), 47.0],
	"wallbrace": [Vector3(-0.543, 1.294, -4.401), Vector3(-0.8, 1.476, -4.812), 37.0],
	"buttonbox": [Vector3(-0.054, 1.121, -4.348), Vector3(-0.197, 0.916, -4.609), 33.0],
	"hotwater": [Vector3(-1.026, 1.474, -4.342), Vector3(-1.272, 1.559, -4.793), 84.0],
	"pressure": [Vector3(-1.115, 1.457, -4.324), Vector3(-1.276, 1.371, -4.66), 36.0],
	"pipes": [Vector3(-1.005, 0.785, -4.327), Vector3(-1.313, 0.847, -4.944), 48.0],
	"stopcock": [Vector3(-1.016, 0.519, -4.606), Vector3(-1.16, 0.437, -4.946), 31.0],
	"bobble": [Vector3(-0.212, 1.287, -4.322), Vector3(-0.377, 1.121, -4.49), 35.0],
	"plank": [Vector3(0.223, 0.895, -4.121), Vector3(0.116, 0.882, -4.428), 38.0],
	"shelfpin": [Vector3(-0.237, 1.431, -4.503), Vector3(0.037, 1.574, -4.73), 36.0],
	"lines": [Vector3(-1.157, 2.018, -3.624), Vector3(-0.59, 2.357, -4.08), 45.0],
	"mouth": [Vector3(0.283, 0.487, -4.283), Vector3(0.171, 0.438, -4.464), 36.0],
	"thumb": [Vector3(5.239, 0.869, -4.225), Vector3(5.158, 0.78, -4.369), 33.0],
	"lapcover": [Vector3(4.692, 1.032, -4.247), Vector3(4.34, 0.785, -4.555), 46.0],
	"tucked": [Vector3(-0.242, 1.048, -3.322), Vector3(-0.554, 1.146, -4.755), 71.0],
	"basketend": [Vector3(-0.027, 1.22, -4.416), Vector3(-0.306, 1.109, -4.676), 35.0],
	"shutoff": [Vector3(-1.032, 1.089, -4.446), Vector3(-1.302, 1.293, -4.907), 52.0],
	"hemline": [Vector3(-0.194, 1.743, -3.824), Vector3(-0.395, 1.964, -4.076), 38.0],
	"bedstead": [Vector3(4.5, 0.29, 1.96), Vector3(4.73, 0.37, 1.18), 50.0],
	"underbed": [Vector3(4.1, 0.083, 1.68), Vector3(4.21, 0.1, 0.93), 53.0],
	"tab": [Vector3(4.14, 0.12, 1.222), Vector3(4.23, 0.1, 0.93), 38.0],
	"beam": [Vector3(3.39, 0.112, 0.15), Vector3(4.68, 0.155, 0.134), 60.0],
	"postfoot": [Vector3(3.55, 0.127, 1.51), Vector3(3.86, 0.146, 1.118), 38.0],
	"headrail": [Vector3(5.16, 1.108, 0.104), Vector3(4.75, 0.86, -0.9), 54.0],
	"casefold": [Vector3(4.94, 0.85, 0.04), Vector3(4.17, 0.67, -0.65), 50.0],
	"stitch": [Vector3(4.432, 0.829, 0.094), Vector3(4.172, 0.58, -0.374), 38.0],
	"throw": [Vector3(4.64, 0.81, 1.54), Vector3(4.68, 0.59, 1.04), 42.0],
	"cuff": [Vector3(3.38, 0.7, -0.03), Vector3(3.91, 0.48, -0.23), 45.0],
	"quilt": [Vector3(4.29, 1.095, 0.53), Vector3(4.47, 0.525, 0.21), 49.0],
	"rushmat": [Vector3(4.927, 0.982, 3.889), Vector3(4.63, 0, 2.85), 71.0],
	"border": [Vector3(3.714, 0.083, 3.266), Vector3(4.106, 0.01, 3.139), 37.0],
	"rosette": [Vector3(4.86, 0.244, 3.15), Vector3(4.63, 0.009, 2.85), 46.0],
	"reedbasket": [Vector3(5.432, 0.277, 2.68), Vector3(6.08, 0.24, 3.15), 48.0],
	"drawstring": [Vector3(5.788, 0.635, 3.364), Vector3(6.08, 0.36, 3.16), 55.0],
	"lugs": [Vector3(5.641, 0.491, 3.027), Vector3(5.869, 0.393, 3.145), 38.0],
	"shelves": [Vector3(4.72, 0.352, -3.357), Vector3(3.121, 0.88, -4.07), 68.0],
	"archives": [Vector3(3.943, 0.155, -3.966), Vector3(3.316, 0.231, -4.131), 59.0],
	"ringfile": [Vector3(3.752, 0.674, -3.685), Vector3(3.259, 0.596, -3.889), 50.0],
	"reference": [Vector3(3.826, 1.02, -3.668), Vector3(3.263, 0.919, -3.85), 46.0],
	"posttray": [Vector3(3.578, 1.375, -4.072), Vector3(3.083, 1.31, -3.979), 40.0],
	"sample": [Vector3(3.46, 1.693, -4.459), Vector3(3.034, 1.712, -4.497), 37.0],
	"bookplate": [Vector3(3.712, 1.702, -3.973), Vector3(3.142, 1.724, -4.207), 46.0],
	"filing": [Vector3(4.175, 0.27, -2.728), Vector3(3.528, 0.355, -3.006), 58.0],
	"paperfeed": [Vector3(3.895, 0.657, -2.855), Vector3(3.54, 0.661, -3.008), 35.0],
	"copyglass": [Vector3(3.868, 1.086, -2.83), Vector3(3.35, 0.778, -3.005), 46.0],
	"copykeys": [Vector3(3.771, 0.798, -3.249), Vector3(3.525, 0.71, -3.15), 31.0],
	"ream": [Vector3(3.85, 0.424, -2.608), Vector3(3.49, 0.382, -2.91), 41.0],
	"pinboard": [Vector3(4.933, 1.798, -4.095), Vector3(4.887, 1.821, -4.93), 50.0],
	"pins": [Vector3(4.583, 1.935, -4.515), Vector3(4.601, 1.895, -4.942), 40.0],
	"prints": [Vector3(5.086, 1.822, -4.57), Vector3(5.23, 1.822, -4.919), 48.0],
	"wastepaper": [Vector3(4.123, 0.123, -3.033), Vector3(3.886, 0.17, -3.47), 47.0],
	"scraps": [Vector3(3.925, 0.55, -3.328), Vector3(3.884, 0.129, -3.472), 46.0],
	"litter": [Vector3(-0.26, 0.19, -3.42), Vector3(0.115, 0.066, -3.62), 48.0],
	"granules": [Vector3(-0.064, 0.269, -3.745), Vector3(0.086, 0.037, -3.685), 43.0],
	"scoop": [Vector3(0.009, 0.48, -3.51), Vector3(0.319, 0.476, -3.62), 50.0],
	"cleanup": [Vector3(-0.66, 0.76, -3.49), Vector3(0.23, 0.82, -3.22), 81.0],
	"bucket": [Vector3(-0.167, 0.397, -3.05), Vector3(0.19, 0.132, -3.244), 57.0],
	"bristles": [Vector3(-0.007, 0.327, -3.51), Vector3(0.244, 0.327, -3.25), 43.0],
	"dustpan": [Vector3(-0.074, 1.103, -3.399), Vector3(0.302, 1.108, -3.213), 53.0],
	"toolhooks": [Vector3(-0.015, 1.54, -3.16), Vector3(0.295, 1.55, -3.225), 39.0],
	"charging": [Vector3(-0.165, 0.154, -2.96), Vector3(0.207, 0.104, -2.885), 47.0],
	"pressing": [Vector3(-0.314, 0.474, -3.141), Vector3(-1.439, 0.669, -3.135), 65.0],
	"pressedge": [Vector3(-1.038, 0.955, -3.29), Vector3(-1.424, 1.049, -3.13), 43.0],
	"foldlegs": [Vector3(-1.5, 0.317, -2.675), Vector3(-1.474, 0.36, -3.127), 54.0],
	"kibble": [Vector3(-1.107, 0.223, -4.335), Vector3(-1.293, 0.228, -4.796), 57.0],
	"gusset": [Vector3(-1.043, 0.634, -4.493), Vector3(-1.313, 0.435, -4.794), 39.0],
	"label": [Vector3(-1.309, 0.276, -4.457), Vector3(-1.301, 0.234, -4.696), 47.0],
	"belt": [Vector3(-1.034, 0.364, -3.047), Vector3(-1.413, 0.272, -3.131), 34.0],
	"pigtail": [Vector3(0.012, 0.25, -2.585), Vector3(0.285, 0.158, -2.843), 52.0],
	"weft": [Vector3(5.567, 0.163, 2.821), Vector3(5.323, 0.012, 2.823), 35.0],
	"elbow": [Vector3(6.102, 0.637, 2.997), Vector3(6.071, 0.274, 3.227), 60.0],
	"stack": [Vector3(3.883, 0.654, -4.22), Vector3(3.244, 0.522, -3.753), 48.0],
	"casementlock": [Vector3(-1.47, 1.23, 4.82), Vector3(-1.615, 1.206, 5.112), 48.0],
	"hingepin": [Vector3(6.402, 1.083, -3.392), Vector3(6.715, 1.005, -3.655), 43.0],
	"windowboard": [Vector3(6.216, 0.965, -2.64), Vector3(6.616, 0.798, -2.934), 46.0],
	"astragal": [Vector3(-1.08, 1.39, 4.75), Vector3(-1.12, 1.6, 5.12), 47.0],
	"eastsash": [Vector3(5.18, 0.39, -2.68), Vector3(6.6, 1.35, -2.975), 72.0],
	"kitchenlock": [Vector3(-4.45, 1.5, -4.65), Vector3(-4.18, 1.294, -5.106), 40.0],
	"milkpane": [Vector3(1.75, 1.153, -4.33), Vector3(1.6, 1.46, -5.109), 62.0],
	"southsill": [Vector3(4.76, 0.48, 4.63), Vector3(4.313, 0.56, 4.995), 52.0],
	"stonecap": [Vector3(-1.4, 0.726, 5.77), Vector3(-1.98, 0.49, 5.27), 48.0],
	"terrace": [Vector3(-4.62, 0.295, 3.21), Vector3(-4.34, 0.89, 5.14), 65.0],
	"sliderpull": [Vector3(-4.16, 0.916, 4.73), Vector3(-4.397, 1.019, 5.09), 45.0],
	"track": [Vector3(-4.14, 0.185, 4.55), Vector3(-4.394, 0.043, 5.123), 45.0],
	"jamb": [Vector3(-3.94, 0.473, 4.84), Vector3(-3.298, 0.247, 5.101), 52.0],
	"rollers": [Vector3(-4.61, 0.2, 4.73), Vector3(-4.42, 0.043, 5.12), 34.0],
	"guitar": [Vector3(4.62, 0.47, -2.9), Vector3(4.22, 0.52, -1.48), 49.0],
	"soundhole": [Vector3(4.06, 0.36, -1.85), Vector3(4.22, 0.37, -1.53), 47.0],
	"bridge": [Vector3(4.311, 0.312, -1.715), Vector3(4.22, 0.285, -1.53), 36.0],
	"strings": [Vector3(4.16, 0.638, -1.747), Vector3(4.22, 0.721, -1.488), 46.0],
	"tuners": [Vector3(4.32, 0.96, -1.71), Vector3(4.22, 0.97, -1.48), 46.0],
	"cradle": [Vector3(4.52, 0.09, -1.9), Vector3(4.22, 0.13, -1.5), 43.0],
	"bout": [Vector3(4.39, 0.37, -1.105), Vector3(4.22, 0.36, -1.43), 55.0],
	"packing": [Vector3(5.766, 0.575, -2.95), Vector3(5.801, 0.268, -1.76), 67.0],
	"carton": [Vector3(5.84, 0.25, -2.05), Vector3(6.26, 0.21, -1.45), 52.0],
	"tape": [Vector3(6.359, 0.497, -1.802), Vector3(6.265, 0.335, -1.566), 42.0],
	"studyfloor": [Vector3(4.07, 0.75, -2.05), Vector3(4.92, 0.03, -3.12), 69.0],
	"turnededge": [Vector3(5.94, 0.15, -2.05), Vector3(5.66, 0.018, -2.35), 40.0],
	"loom": [Vector3(4.35, 0.119, -3.036), Vector3(4.72, 0.052, -4.35), 60.0],
	"strip": [Vector3(4.81, 0.23, -4.345), Vector3(4.986, 0.035, -4.8), 51.0],
	"strain": [Vector3(5.17, 0.143, -4.656), Vector3(5.013, 0.05, -4.8), 49.0],
	"wallplug": [Vector3(3.648, 0.204, -4.719), Vector3(3.4, 0.27, -4.977), 42.0],
	"riser": [Vector3(4.795, 0.229, -4.652), Vector3(5.037, 0.432, -4.914), 57.0],
	"bottleshelf": [Vector3(1.91, 1.54, -4.21), Vector3(2.45, 1.41, -4.88), 50.0],
	"brace": [Vector3(2.38, 1.03, -4.49), Vector3(2.2, 1.28, -4.893), 47.0],
	"bathbasket": [Vector3(1.46, 0.27, -3.11), Vector3(0.77, 0.29, -2.79), 58.0],
	"basketlid": [Vector3(1.22, 0.85, -2.53), Vector3(0.76, 0.56, -2.79), 55.0],
	"basketopen": [Vector3(0.93, 0.96, -3.15), Vector3(0.74, 0.46, -2.79), 58.0],
	"basketpin": [Vector3(1.246, 0.65, -3.116), Vector3(0.967, 0.547, -2.799), 42.0],
	"bathseat": [Vector3(1.39, 0.16, -4.18), Vector3(1.72, 0.16, -4.63), 49.0],
	"wedges": [Vector3(1.41, 0.54, -4.4), Vector3(1.69, 0.31, -4.6), 42.0],
	"tufting": [Vector3(1.45, 0.12, -3.42), Vector3(1.56, 0.01, -3.8), 41.0],
	"bathmat": [Vector3(1.9, 0.94, -3.5), Vector3(1.59, 0, -3.91), 60.0],
	"scales": [Vector3(2.25, 0.23, -3.08), Vector3(2.54, 0.03, -2.83), 56.0],
	"scaledial": [Vector3(2.46, 0.19, -2.79), Vector3(2.54, 0.048, -2.93), 44.0],
	"soak": [Vector3(1.952, 0.48, -3.065), Vector3(0.89, 0.576, -4.238), 62.0],
	"taptub": [Vector3(1.12, 0.917, -4.33), Vector3(0.86, 0.708, -4.796), 47.0],
	"taphead": [Vector3(0.727, 0.87, -4.655), Vector3(0.766, 0.732, -4.835), 37.0],
	"bathplug": [Vector3(0.888, 0.673, -4.287), Vector3(0.86, 0.289, -4.642), 53.0],
	"waste": [Vector3(0.82, 0.328, -4.383), Vector3(0.862, 0.208, -4.59), 42.0],
	"overflow": [Vector3(1.015, 0.539, -4.531), Vector3(0.86, 0.534, -4.838), 35.0],
	"rainhead": [Vector3(0.986, 1.697, -4.48), Vector3(0.88, 2.029, -4.68), 48.0],
	"gooseneck": [Vector3(1.44, 1.78, -4.207), Vector3(0.795, 2.054, -4.67), 51.0],
	"canopy": [Vector3(1.636, 1.507, -3.226), Vector3(0.86, 2.094, -4.092), 69.0],
	"showerbrace": [Vector3(0.864, 1.187, -4.556), Vector3(0.556, 1.052, -4.69), 48.0],
	"rings": [Vector3(0.875, 1.846, -4.322), Vector3(0.547, 1.98, -4.249), 43.0],
	"openrail": [Vector3(-4.663, 0.366, 4.225), Vector3(-4.245, 0.268, 5.109), 61.0],
	"latchfoot": [Vector3(-3.86, 0.146, 4.856), Vector3(-3.28, 0.032, 5.139), 32.0],
	"dropper": [Vector3(0.974, 2.21, -3.829), Vector3(0.87, 1.996, -3.332), 57.0],
	"crowncap": [Vector3(1.355, 2.271, -3.623), Vector3(0.86, 2.57, -3.49), 54.0],
	"adaptor": [Vector3(4.845, 0.129, -4.465), Vector3(4.755, 0.026, -4.722), 53.0],
	"socketplate": [Vector3(3.493, 0.408, -4.857), Vector3(3.4, 0.272, -4.97), 38.0],
	"endpin": [Vector3(4.068, 0.057, -1.647), Vector3(4.22, 0.129, -1.479), 44.0],
	"supply": [Vector3(0.984, 0.835, -4.473), Vector3(0.625, 0.71, -4.727), 40.0],
	"aeratorbath": [Vector3(0.767, 0.657, -4.419), Vector3(0.86, 0.746, -4.624), 35.0],
}

const OPEN_LEAVES := {
	"basketopen": ["Bath/BasketLid"],
	"openrail": ["GlassDoor"],
	"wardrobe": ["Bedroom/Wardrobe/WardrobeLeft", "Bedroom/Wardrobe/WardrobeRight"],
	"shirts": ["Bedroom/Wardrobe/WardrobeLeft", "Bedroom/Wardrobe/WardrobeRight"],
	"hanger": ["Bedroom/Wardrobe/WardrobeLeft", "Bedroom/Wardrobe/WardrobeRight"],
	"drum": ["Utility/Washer/WasherDoor"],
	"doorpin": ["Utility/Washer/WasherDoor"],
	"tumble": ["Utility/Dryer/DryerDoor"],
	"bowl": ["Bath/ToiletLid"],
	"drawer": ["Hall/Console/ConsoleDrawer"],
	"dovetail": ["Bedroom/Dresser/BedroomDrawer3"],
	"stationery": ["Office/OfficePiece0/DeskDrawer2"],
	"plumbing": ["Bath/BasinDoorLeft", "Bath/BasinDoorRight"],
	"clip": ["Bath/BasinDoorLeft", "Bath/BasinDoorRight"],
}


## A successful file write can still leave a blank frame. Sample the small
## contact-sheet tile so the check costs the same at all capture resolutions.
func _has_detail(tile: Image) -> bool:
	var low := 1.0
	var high := 0.0
	for y in range(4, tile.get_height(), 8):
		for x in range(4, tile.get_width(), 8):
			var value := tile.get_pixel(x, y).get_luminance()
			low = minf(low, value)
			high = maxf(high, value)
			if high - low > 0.025: return true
	return false


const OPEN_DOORS := {
	"rack": "Kitchen/Dishwasher/Dishwasher",
	"tines": "Kitchen/Dishwasher/Dishwasher",
	"oven": "Kitchen/Stove/OvenDoor",
}


## Exercise the real hinge and the signal that exposes the interior.
## Leave each appliance closed for the next view.
func _appliance(path: String, open: bool) -> void:
	var door := World.house.get_node_or_null(path) as Leaf
	var inside := World.house.get_node_or_null(path + "Inside") as Node3D
	if not expect(door != null and inside != null, path + " has a door and interior"): return
	door.open(1.0 if open else 0.0, 6.0)
	for i in 90:
		await get_tree().physics_frame
		if not door.is_moving(): break
	expect(door.amount > 0.97 if open else door.amount < 0.03, path + (" opens" if open else " shuts"))
	expect(inside.visible == open, path + " interior visible only with door open")


## Check the two scheduled lights and the brightness sent to their meshes
## independently of how the camera exposes the room.
func _check_lamp(id: StringName, hour: float) -> void:
	if not expect(World.light.lamps.has(id), "%s is present" % id): return
	var expected := 0.0
	for h: Array in LivingHours.HOURS[id]:
		if hour >= h[0] and hour < h[1]: expected = h[2]
	expect(World.light.is_on(id) == (expected > 0.0), "%s follows the clock" % id)
	var body := (World.light.lamps[id].node as Node).get_node("Body") as GeometryInstance3D
	var value: Variant = body.get_instance_shader_parameter(&"on")
	expect(is_equal_approx(float(value) if value != null else 0.0, expected), "%s shade matches the bulb" % id)


## The rope and brass details are visual. The cat should still find the
## same landing surface and toys should stay inside all eight sides.
func _check_contacts(views: PackedStringArray) -> void:
	if views.has("toybin"):
		var centre: Vector3 = load("res://src/house/rooms/living.gd").place(&"toys").origin
		var p := centre + Vector3.UP * 0.08
		var base := World.ray(p, centre, World.L_FURNITURE)
		expect(not base.is_empty() and absf(base.position.y - 0.012) < 0.001, "the toy basket has a low floor")
		var walls := 0
		for i in 8:
			var hit := World.ray(p, p + Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 8.0) * 0.20, World.L_FURNITURE)
			if not hit.is_empty() and absf(p.distance_to(hit.position) - 0.147) < 0.001: walls += 1
		expect(walls == 8, "all eight walls retain the toys")
	if views.has("espresso"):
		var c := Vector3(-2.86, 1.25, -4.765)
		var hit := World.ray(c + 0.06 * Vector3.UP, c - 0.06 * Vector3.UP, World.L_FURNITURE)
		expect(not hit.is_empty() and c.distance_to(hit.position) < 0.001, "the coffee machine keeps its landing height")
		var milk_clear := false
		for item: Dictionary in Plan.loose:
			if item.kind != &"milk_carton": continue
			var box := BoxShape3D.new()
			box.size = Vector3(0.070, 0.182, 0.070)
			var query := PhysicsShapeQueryParameters3D.new()
			query.shape = box
			query.transform = item.at * Kit.put(0, 0.095, 0)
			query.collision_mask = World.L_FURNITURE
			milk_clear = World.house.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()
		expect(milk_clear, "the milk carton clears the coffee machine and paper roll")
	if views.has("hedge"):
		var bushes := World.house.garden.get_node("Bushes") as MultiMeshInstance3D
		var berries := World.house.garden.get_node("Winterberry") as MultiMeshInstance3D
		if not expect(bushes != null and berries != null, "both shrub layers exist"): return
		var b := bushes.multimesh
		var w := berries.multimesh
		if not expect(b.instance_count == 15 and w.instance_count == 15, "fifteen planted shrubs"): return
		var rooted := 0
		for i in b.instance_count:
			var t := b.get_instance_transform(i)
			var low := (t * b.mesh.get_aabb()).position.y
			if t.is_equal_approx(w.get_instance_transform(i)) and low <= Garden.height(t.origin.x, t.origin.z): rooted += 1
		expect(rooted == b.instance_count, "all berry stems follow shrubs that reach the snow")


## Check the visible state and the warmth the cat feels against the
## automatic fire. Include a late-night capture to exercise the embers.
func _check_fire() -> void:
	var fire := World.house.get_node_or_null("Living/Fireplace") as LivingFire
	if not expect(fire != null and fire.automatic, "scheduled fireplace present"): return
	var hearth := fire.get_node_or_null("Hearth") as StaticBody3D
	var flames := fire.get_node_or_null("Flames") as MeshInstance3D
	if not expect(hearth != null and flames != null, "stone hearth and flame mesh present"): return
	expect(flames.visible == (fire.strength > 0.16), "flames subside to embers at night")
	expect(hearth.has_meta("warm") == (fire.strength > 0.2), "hearth warmth follows the fire")
	if hearth.has_meta("warm"):
		expect(is_equal_approx(float(hearth.get_meta("warm")), fire.strength), "the cat feels the current heat")
	expect(World.light.is_on(&"fire"), "the embers still cast light")


## Landings and scratchable posts must remain at the heights used by the jump finder.
func _check_cat_furniture() -> void:
	var living: Script = load("res://src/house/rooms/living.gd")
	var tree: Transform3D = living.place(&"cat_tree")
	for local: Vector3 in [Vector3(0, LivingCat.HOUSE, 0), Vector3(0.10, LivingCat.MIDDLE, 0.02), Vector3(-0.06, LivingCat.TOP, 0.02)]:
		var top := tree * local
		var hit := World.ray(top + Vector3.UP * 0.05, top - Vector3.UP * 0.05, World.L_FURNITURE)
		expect(not hit.is_empty() and top.distance_to(hit.position) < 0.001, "the cat tree supports a landing at %.2f m" % local.y)
	for x: float in [0.115, -0.12]:
		var hit := World.ray(tree * Vector3(x, 0.65, -0.10), tree * Vector3(x, 0.65, 0.14), World.L_FURNITURE)
		expect(not hit.is_empty() and hit.collider.is_in_group("climbable") and hit.collider.has_meta("scratch"), "the post at %.3f m is within reach" % x)
	var bed: Transform3D = living.place(&"cat_bed")
	var pad := World.ray(bed * Vector3(0, 0.12, 0), bed.origin, World.L_FURNITURE)
	expect(not pad.is_empty() and pad.collider.has_meta("bed") and is_equal_approx(float(pad.collider.get_meta("bounce", 0.0)), 0.6), "the centre of the bed still cushions the landing")


func _check_fittings() -> void:
	var works := World.house.get_node_or_null("Bath/ToiletWorks") as Node3D
	if not expect(works != null and works.is_in_group(&"toilet_works"), "the plumbing is connected"): return
	for key in ["Lever", "Water"]:
		var part := works.get_node_or_null(key) as Node3D
		var at := BathFixtures.LEVER if key == "Lever" else BathFixtures.WATER
		expect(part != null and part.global_position.is_equal_approx(BathParts.TOILET * at), "%s keeps its working position" % key)
	var lid := World.house.get_node_or_null("Bath/ToiletLid") as Leaf
	expect(lid != null and is_equal_approx(lid.travel, deg_to_rad(86.0)), "the seat lid can travel the full arc")
	var ledge := BathParts.TOILET * Vector3(0.09, 0.825, 0.085)
	var shelf := World.ray(ledge + Vector3.UP * 0.05, ledge - Vector3.UP * 0.05, World.L_FURNITURE)
	expect(not shelf.is_empty() and shelf.position.distance_to(ledge) < 0.001, "the spare roll has a solid ledge")


## Follow the real instance slots. Both keys pivot behind their playing
## surfaces, so the front edge should move down 9 mm and return exactly.
func _check_piano() -> void:
	var piano := World.house.get_node_or_null("Living/LivingPiano") as LivingPiano
	if not expect(piano != null, "the upright is in place"): return
	var count := 0
	for black: bool in [false, true]:
		var rows := piano.get_node("EbonyKeys" if black else "IvoryKeys") as MultiMeshInstance3D
		var keys := rows.multimesh
		if not expect(keys.instance_count == (36 if black else 52), "%s has all keys" % rows.name): continue
		var edge := Vector3.FORWARD * (0.114 if black else 0.180)
		for i in keys.instance_count:
			var rest := keys.get_instance_transform(i)
			var key := piano.key_at(rows.to_global(rest * edge))
			if key < 0 or piano.is_black(key) != black: continue
			piano.press(key, 1.0)
			var down := keys.get_instance_transform(i) * edge
			piano.press(key, 0.0)
			if absf((rest * edge).y - down.y - 0.009) < 0.0001 and rest.is_equal_approx(keys.get_instance_transform(i)):
				count += 1
	expect(count == 88, "all 88 keys move and return independently (%d passed)" % count)


func _check_upholstery() -> void:
	var living: Script = load("res://src/house/rooms/living.gd")
	for id: StringName in [&"sofa", &"armchair"]:
		var at: Transform3D = living.place(id)
		var height := LivingSofa.FREE + 0.297 if id == &"sofa" else 0.46
		var point := at * Vector3(0, height, -0.10)
		var hit := World.ray(point + Vector3.UP * 0.08, point - Vector3.UP * 0.05, World.L_FURNITURE)
		var bounce := 0.95 if id == &"sofa" else 0.9
		expect(not hit.is_empty() and point.distance_to(hit.position) < 0.001 and is_equal_approx(float(hit.collider.get_meta("bounce", 0.0)), bounce), "%s cushions the landing at %.3f m" % [id, height])
	var sofa: Transform3D = living.place(&"sofa")
	for i in 2:
		var x := (i - 0.5) * (LivingSofa.WIDE - LivingSofa.ARM)
		var hit := World.ray(sofa * Vector3(x, 0.36, -0.56), sofa * Vector3(x, 0.36, -0.39), World.L_FURNITURE)
		if not expect(not hit.is_empty() and hit.collider.has_meta("scratch") and hit.collider.has_meta("claws"), "sofa corner %d can be scratched" % i): continue
		var claws: Array = hit.collider.get_meta("claws")
		var velvet := claws[0] as ShaderMaterial
		var before: Array = velvet.get_shader_parameter("claw").duplicate()
		LivingSofa.scratch(hit.collider, 0.01)
		var now: Array = velvet.get_shader_parameter("claw")
		velvet.set_shader_parameter("claw", before)
		expect(claws[1] == i and is_equal_approx(now[i].w, minf(1.0, before[i].w + 0.01)) and now[1 - i] == before[1 - i], "only the touched corner changes")
	var path := World.ray(sofa * Vector3(0, 0.11, -0.54), sofa * Vector3(0, 0.11, 0.54), World.L_FURNITURE)
	expect(path.is_empty(), "the cat still fits beneath the sofa")


func _check_pantry() -> void:
	for y: float in KitchenPlaces.BOARDS:
		var point := KitchenPlaces.SHELF * Vector3(0.034, y, 0.299)
		var board := World.ray(point + Vector3.UP * 0.09, point - Vector3.UP * 0.03, World.L_FURNITURE)
		expect(not board.is_empty() and point.distance_to(board.position) < 0.001, "open shelf has a clear front edge at %.2f m" % y)
	var rim := KitchenPlaces.BAR * Vector3(0.15, KitchenPlaces.BAR_TOP, 0.24)
	var bar := World.ray(rim + Vector3.UP * 0.05, rim - Vector3.UP * 0.05, World.L_FURNITURE)
	expect(not bar.is_empty() and rim.distance_to(bar.position) < 0.001, "the oak overhang is still a landing")
	var radio := KitchenPlaces.SHELF * Vector3(0.24, KitchenPlaces.BOARDS[3] + 0.17, 0.15)
	var top := World.ray(radio + Vector3.UP * 0.05, radio - Vector3.UP * 0.05, World.L_FURNITURE)
	expect(not top.is_empty() and radio.distance_to(top.position) < 0.001, "the radio still supports a paw")


func _check_landings(views: PackedStringArray) -> void:
	if views.has("velvet") or views.has("snags"): _check_upholstery()
	if views.has("bar") or views.has("shelving"): _check_pantry()
	if views.has("keys"): _check_piano()
	if views.has("bench"):
		for y: float in [0.068, 0.275, 0.5]:
			var p := HallParts.COATS * Vector3(0.42, y, 0.206)
			var hit := World.ray(p + Vector3.UP * 0.04, p - Vector3.UP * 0.04, World.L_FURNITURE)
			expect(not hit.is_empty() and p.distance_to(hit.position) < 0.001, "the slat at %.3f m supports a paw" % y)
	if views.has("folios"):
		var at: Transform3D = load("res://src/house/rooms/living.gd").place(&"bookcase")
		for gap: Vector2 in [Vector2(0.0, 0), Vector2(-0.31, 2), Vector2(0.29, 4)]:
			var p := at * Vector3(gap.x, LivingBooks.shelf_y(int(gap.y)), -0.18)
			var hit := World.ray(p + Vector3.UP * 0.23, p - Vector3.UP * 0.03, World.L_FURNITURE)
			expect(not hit.is_empty() and p.distance_to(hit.position) < 0.001, "bookcase shelf %d keeps its clear landing" % (int(gap.y) + 1))
	if views.has("faucet"):
		var p := KitchenLife.SPOUT
		var hit := World.ray(p, p - Vector3.UP * 0.5, World.L_FURNITURE)
		expect(not hit.is_empty() and absf(hit.position.y - KitchenLife.SINK_FLOOR) < 0.001, "the tap drips into the basin")


func _landing(point: Vector3, label: String) -> void:
	var hit := World.ray(point + Vector3.UP * 0.057, point - Vector3.UP * 0.041, World.L_FURNITURE)
	expect(not hit.is_empty() and point.distance_to(hit.position) < 0.001, label + " keeps its contact height")


func _check_dining() -> void:
	_landing(KitchenPlaces.TABLE + Vector3(0.24, 0.745, 0.06), "oak tabletop")
	for i in KitchenPlaces.CHAIRS.size():
		var chair: Array = KitchenPlaces.CHAIRS[i]
		_landing(Vector3(chair[0], 0.480 if i == 0 else 0.450, chair[1]), "chair %d" % i)
	for stool: Array in KitchenPlaces.STOOLS:
		_landing(Vector3(stool[0], 0.720, stool[1]), "stool at %.2f" % stool[0])


func _check_plants() -> void:
	var living: Script = load("res://src/house/rooms/living.gd")
	var pot: Transform3D = living.place(&"monstera")
	_landing(pot * Vector3(0.05, 0.27, 0), "monstera planter")
	_landing(living.place(&"fern") * Vector3(0.04, 0.63, 0), "fern pot")
	_landing(living.place(&"wall_shelf") * Vector3(0.16, 1.52, -0.112), "shelf beneath the books")
	var fronds := World.ray(pot * Vector3(0.0, 0.38, -0.27), pot * Vector3(0.0, 0.38, 0.27), World.L_FURNITURE)
	expect(fronds.is_empty(), "the fronds still let the cat through")


func _check_entry_light() -> void:
	var hour := float(World.clock.hour)
	var expected := hour >= 16.0 and hour < 22.8 or hour >= 6.5 and hour < 7.6
	if not expect(World.light.lamps.has(&"entry_table"), "entry lamp is present"): return
	# HallLife polls the clock once per second.
	for i in 90:
		if World.light.is_on(&"entry_table") == expected: break
		await get_tree().physics_frame
	expect(World.light.is_on(&"entry_table") == expected, "entry lamp follows its schedule")
	var body := World.house.get_node("Hall/Life/EntryTableLamp/BrassAndLinen") as GeometryInstance3D
	var glow: Variant = body.get_instance_shader_parameter(&"on")
	expect(is_equal_approx(float(glow) if glow != null else 0.0, 1.0 if expected else 0.0), "entry shade and bulb agree")


func _check_glow(id: StringName, mesh: String, strength: float) -> void:
	if not expect(World.light.lamps.has(id), "%s is present" % id): return
	var enabled := strength > 0.0
	# BedroomLife polls the time every half second.
	for i in 60:
		if World.light.is_on(id) == enabled: break
		await get_tree().physics_frame
	expect(World.light.is_on(id) == enabled, "%s follows the clock" % id)
	var body := (World.light.lamps[id].node as Node).get_node_or_null(mesh) as GeometryInstance3D
	if not expect(body != null, "%s has its fitting" % id): return
	var glow: Variant = body.get_instance_shader_parameter(&"on")
	expect(is_equal_approx(float(glow) if glow != null else 0.0, strength), "%s glow follows the lamp strength" % id)


func _check_room_lights(views: PackedStringArray) -> void:
	var h := float(World.clock.hour)
	if views.has("bedside") or views.has("reading"):
		var left := h >= 19.0 and h < 22.8 or h >= 6.5 and h < 7.4
		var right: bool = h >= 20.4 and h < 23.1 or h >= 6.7 and h < 7.5 or World.human != null and World.human.get(&"bed_lamp") == true
		await _check_glow(&"bed_left", "Lamp", 1.0 if left else 0.0)
		await _check_glow(&"bed_right", "Lamp", 1.0 if right else 0.0)
	if views.has("anglepoise"):
		var desk_level := 0.8 if h >= 8.7 and h < 12.4 else (1.0 if h >= 14.6 and h < 18.0 else 0.0)
		await _check_glow(&"desk", "Anglepoise", desk_level)
	if views.has("opal"):
		var level := 1.0 if h >= 7.7 and h < 8.5 else (0.45 if h >= 16.1 and h < 22.5 else 0.0)
		await _check_glow(&"bath_mirror", "OpalGlobes", level)


func _check_surfaces(views: PackedStringArray) -> void:
	_check_landings(views)
	if views.has("casementlock"):
		for key: StringName in Plan.OPENINGS:
			var o: Dictionary = Plan.OPENINGS[key]
			if o.kind != "window": continue
			var at := Shell.frame(o)
			var glass := World.ray(at * Vector3(0.12, o.sill + 0.3, 0.01), at * Vector3(0.12, o.sill + 0.3, -0.28), World.L_WORLD)
			expect(not glass.is_empty() and glass.collider.name == "Glass_" + key, "%s retains its glass collider" % key)
			var sill := at * Vector3(-0.15, o.sill + 0.008, 0.023)
			var ledge := World.ray(sill + Vector3.UP * 0.04, sill - Vector3.UP * 0.035, World.L_WORLD)
			expect(not ledge.is_empty() and ledge.position.distance_to(sill) < 0.001, "%s sill keeps its landing height" % key)
		var slider := World.house.get_node("GlassDoor") as Leaf
		expect(slider.locked and slider.slides and slider.amount < 0.001, "the porch door begins shut and locked")
	if views.has("guitar"):
		_landing(Vector3(4.28, 0.009, -2.55), "office rug")
		_landing(Vector3(4.99, 0.04, -4.80), "power strip")
		_landing(Vector3(6.43, 0.348, -1.48), "sealed carton")
		var body := World.ray(Vector3(4.22, 0.375, -1.65), Vector3(4.22, 0.375, -1.35), World.L_FURNITURE)
		expect(not body.is_empty() and absf(body.position.z + 1.525) < 0.001, "guitar body stays in its original footprint")
	if views.has("bathbasket"):
		_landing(BathParts.BASKET + Vector3.UP * 0.571, "wicker lid")
		_landing(BathParts.BASKET + Vector3.UP * 0.020, "hamper base")
		_landing(BathParts.STOOL + Vector3.UP * 0.320, "stool seat")
		_landing(BathParts.MAT + Vector3.UP * 0.014, "bath mat")
		_landing(Vector3(2.54, 0.044, -2.83), "scales")
		_landing(Vector3(2.42, BathParts.SHELF_TOP, -4.855), "bottle shelf")
		_landing(BathParts.TUB + Vector3.UP * 0.21, "tub floor")
	if views.has("bedstead"):
		# A correctly placed landing can hide a rotated visual mattress.
		var bedding := World.house.get_node("Bedroom/Build/MattressSheetPillows") as MeshInstance3D
		var bounds: AABB = bedding.global_transform * bedding.get_aabb()
		expect(absf(bounds.position.y - 0.30) < 0.005 and bounds.end.y < 0.81 and bounds.size.z > 2.0 and bounds.size.x > 1.58, "bedding lies flat and meets the deck")
		var pad := World.ray(Vector3(4.65, 0.62, 0.33), Vector3(4.65, 0.50, 0.33), World.L_FURNITURE)
		expect(not pad.is_empty() and absf(pad.position.y - 0.5825) < 0.001 and is_equal_approx(float(pad.collider.get_meta("bounce", 0)), 1.0), "the duvet still cushions a landing")
		_landing(Vector3(4.26, 0.625, -0.545), "left pillow")
		_landing(Vector3(4.23, 0.178, 0.69), "underbed storage")
		var gap := World.ray(Vector3(3.61, 0.148, 0.28), Vector3(5.64, 0.148, 0.28), World.L_FURNITURE)
		expect(gap.is_empty(), "the cat can pass below the bed rails")
	if views.has("rushmat"):
		var rug := World.ray(Vector3(4.63, 0.04, 2.85), Vector3(4.63, 0.002, 2.85), World.L_FURNITURE)
		expect(not rug.is_empty() and rug.collider.has_meta("scratch") and is_equal_approx(rug.position.y, 0.012), "the rug stays scratchable at twelve millimetres")
	if views.has("reedbasket"):
		_landing(Vector3(6.08, 0.022, 3.15), "hamper floor")
		var hollow := World.ray(Vector3(6.08, 0.51, 3.15), Vector3(6.08, 0.04, 3.15), World.L_FURNITURE)
		expect(hollow.is_empty(), "the liner leaves the hamper open")
	if views.has("filing"):
		_landing(Vector3(3.35, OfficeParts.CAB_TOP + 0.215, -3.005), "scanner glass")
		_landing(Vector3(3.35, 0.344, -2.91), "paper shelf")
		for y: float in OfficeParts.BOARDS:
			_landing(OfficeParts.SHELF * Vector3(0.03, y, 0.23), "office shelf at %.2f" % y)
	if views.has("litter"):
		_landing(Vector3(-0.051, 0.098, -3.62), "tray rim")
		_landing(Vector3(-1.30, 0.43, -4.815), "food sack")
		var dock := get_tree().get_first_node_in_group(&"vacuum_dock") as Node3D
		expect(dock != null and dock.global_position.distance_to(Vector3(0.185, 0, -2.885)) < 0.001, "the robot keeps its return point")
	if views.has("wardrobe"):
		_landing(Vector3(3.005, 2.19, 2.55), "wardrobe cornice")
	if views.has("valet"):
		_landing(Vector3(5.94, 0.457, 4.03), "bedroom chair")
	if views.has("typeface"):
		_landing(Vector3(5.01, OfficeParts.TOP + 0.022, -4.325), "keyboard")
		_landing(Vector3(5.32, OfficeParts.TOP + 0.038, -4.33), "mouse")
	if views.has("anglepoise"):
		_landing(Vector3(5.52, OfficeParts.TOP + 0.024, -4.78), "task lamp base")
	if views.has("utility") or views.has("hamper"):
		_landing(Vector3(-0.085, UtilityParts.TOP, -4.518), "laundry counter")
		_landing(Vector3(0.118, UtilityParts.SHELF, -4.865), "utility shelf")
		var basket := get_tree().get_first_node_in_group(&"warm_basket") as Sled
		if expect(basket != null, "the laundry basket is still movable"):
			expect(basket.get_meta("warm", false) and basket.get_meta("scratch", false), "warm towels and scratchable rushes")
			expect(is_equal_approx(basket.deck, 0.053) and is_equal_approx(basket.rim, 0.225), "the basket retains its climb height")
			var shade := basket.get_node_or_null("BasketShadow") as MeshInstance3D
			expect(shade != null and shade.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY, "the hollow shadow follows the basket")
	if views.has("nightstand") or views.has("bedside"):
		_landing(Vector3(3.40, BedroomParts.LEFT_TOP, -0.35), "oak bedside table")
		_landing(Vector3(5.99, BedroomParts.RIGHT_TOP, -0.345), "painted bedside table")
	if views.has("dresser"):
		_landing(Vector3(3.13, BedroomParts.DRESSER_TOP, 4.46), "chest of drawers")
	if views.has("deskfront"):
		_landing(Vector3(4.65, OfficeParts.TOP, -4.24), "desk")
	if views.has("vanity"):
		_landing(BathParts.BASIN * Vector3(0.29, BathParts.COUNTER, 0.21), "vanity top")
		_landing(BathParts.BASIN * Vector3(0.10, 0.693, 0.255), "basin floor")
	if views.has("spindles") or views.has("seatpad"): _check_dining()
	if views.has("monstera") or views.has("pothos"): _check_plants()
	if views.has("entry"):
		_landing(HallParts.CONSOLE * Vector3(0.12, HallParts.TOP, 0.23), "console")
		_landing(HallParts.CONSOLE * Vector3(0.07, HallParts.SHELF, 0.17), "lower shelf")
	if views.has("trunk"):
		_landing(HallParts.CHEST * Vector3(0.132, HallParts.LID, 0.20), "chest lid")
	if views.has("cattree") or views.has("catbed"): _check_cat_furniture()
	if views.has("porcelain") or views.has("fittings"): _check_fittings()
	if views.has("drainer"):
		var centre := KitchenParts.NORTH * Vector3(-3.53, KitchenParts.TOP + 0.10, 0.255)
		var rack := World.ray(centre + Vector3.UP * 0.04, centre - Vector3.UP * 0.04, World.L_FURNITURE)
		expect(not rack.is_empty() and rack.position.distance_to(centre) < 0.001, "the dish rack keeps its landing height")
	if views.has("fireplace"):
		var beam := Vector3(-6.055, LivingFire.SHELF, 3.14)
		var hit := World.ray(beam + Vector3.UP * 0.10, beam - Vector3.UP * 0.08, World.L_FURNITURE)
		expect(not hit.is_empty() and hit.collider.name == &"Mantel" and beam.distance_to(hit.position) < 0.001, "the cat can land on the mantel")
		var guard := World.ray(Vector3(-6.0, 0.30, 3.14), Vector3(-6.5, 0.30, 3.14), World.L_FURNITURE)
		expect(not guard.is_empty() and guard.collider.name == &"TooHot", "the firebox still blocks the cat")
	if views.has("pegs"):
		var ledge := HallParts.COATS * Vector3(0.24, 1.94, 0.14)
		var top := World.ray(ledge + Vector3.UP * 0.05, ledge - Vector3.UP * 0.05, World.L_FURNITURE)
		expect(not top.is_empty() and ledge.distance_to(top.position) < 0.001, "the oak shelf above the coats remains solid")
		var bag := HallParts.COATS * Vector3(0.47, 1.3025, 0.3)
		var flap := World.ray(bag + Vector3.UP * 0.05, bag - Vector3.UP * 0.05, World.L_FURNITURE)
		expect(not flap.is_empty() and bag.distance_to(flap.position) < 0.001, "the satchel keeps its contact height")
		var scarf := World.house.get_node_or_null("Hall/Build/LongScarf") as Node3D
		if expect(scarf != null, "the long scarf hangs from the rail"):
			expect(scarf.is_in_group("climbable") and scarf.has_meta("scratch"), "the scarf can be climbed and scratched")
			var hit := World.ray(Vector3(1.70, 0.55, 2.0), Vector3(2.10, 0.55, 2.0), World.L_FURNITURE)
			expect(not hit.is_empty() and hit.collider.is_in_group("climbable"), "the lower scarf is within reach")
	if views.has("knives"):
		for top: Vector3 in [Vector3(-2.545, 1.16, -4.85), Vector3(-3.2, 1.32, -4.942)]:
			var hit := World.ray(top + Vector3.UP * 0.06, top - Vector3.UP * 0.08, World.L_FURNITURE)
			expect(not hit.is_empty() and top.distance_to(hit.position) < 0.001, "wooden counter accessory keeps its height at %s" % top)


func _position_leaf(path: String, raised: bool) -> void:
	var lid := World.house.get_node(path) as Leaf
	lid.open(1.0 if raised else 0.0, 4.0)
	for i in 90:
		await get_tree().physics_frame
		if not lid.is_moving(): break
	expect(lid.amount > 0.98 if raised else lid.amount < 0.02, path + (" opens fully" if raised else " closes again"))


## Check the triangles the lamps see, independent of the physics shapes.
## Limit GPU readback to --geometry and to cells crossing the short segment.
func _casts(cells: Array[MeshInstance3D], a: Vector3, b: Vector3) -> bool:
	for cell in cells:
		var start := cell.to_local(a)
		var end := cell.to_local(b)
		if cell.get_aabb().intersects_segment(start, end) == null: continue
		var points := cell.mesh.get_faces()
		for i in range(0, points.size(), 3):
			if Geometry3D.segment_intersects_triangle(start, end, points[i], points[i + 1], points[i + 2]) != null:
				return true
	return false


func _check_shadows(room: String, cells: Array[MeshInstance3D]) -> void:
	if room == "Bedroom":
		expect(_casts(cells, Vector3(4.35, 0.35, 1.19), Vector3(4.35, 0.185, 1.19)), "the bed rail casts a shadow")
		expect(not _casts(cells, Vector3(3.61, 0.148, 0.28), Vector3(5.64, 0.148, 0.28)), "light travels below the bed")
		expect(_casts(cells, Vector3(4.778, 0.024, 2.708), Vector3(4.778, 0.002, 2.708)), "the woven rug casts a shallow shadow")
		expect(not _casts(cells, Vector3(6.08, 0.51, 3.15), Vector3(6.08, 0.04, 3.15)), "light enters the linen hamper")
		expect(_casts(cells, Vector3(2.56, 0.63, 2.65), Vector3(2.45, 0.63, 2.65)), "the wardrobe back casts a shadow")
		expect(not _casts(cells, Vector3(3.13, 0.06, 2.65), Vector3(2.45, 0.06, 2.65)), "light reaches between wardrobe feet")
		for centre: Vector3 in [BedroomParts.LEFT, BedroomParts.RIGHT]:
			expect(_casts(cells, centre + Vector3(0.09, 0.60, 0.12), centre + Vector3(0.09, 0.48, 0.12)), "bedside top casts a shadow at %s" % centre)
			expect(not _casts(cells, centre + Vector3(0.06, 0.11, 0.30), centre + Vector3(0.06, 0.11, -0.30)), "space under the shelf stays open at %s" % centre)
	if room == "Utility":
		expect(_casts(cells, Vector3(-1.34, 0.74, -3.146), Vector3(-1.49, 0.74, -3.146)), "the ironing board shades the wall")
		expect(_casts(cells, Vector3(-1.30, 0.22, -4.60), Vector3(-1.30, 0.22, -4.8)), "the food sack casts a shadow")
		expect(_casts(cells, Vector3(-0.085, 0.91, -4.518), Vector3(-0.085, 0.85, -4.518)), "the worktop casts a shadow")
		for x: float in [-0.49, 0.02]:
			expect(not _casts(cells, Vector3(x, 0.427, -4.448), Vector3(x, 0.427, -4.80)), "light enters the drum at %.2f" % x)
			expect(_casts(cells, Vector3(x, 0.427, -4.80), Vector3(x, 0.427, -4.985)), "the drum back blocks light at %.2f" % x)
	if room == "Office":
		expect(_casts(cells, Vector3(4.25, 0.27, -1.66), Vector3(4.25, 0.27, -1.32)), "the guitar body blocks light")
		expect(_casts(cells, Vector3(6.26, 0.40, -1.31), Vector3(6.26, 0.31, -1.31)), "the carton casts a lid shadow")
		expect(_casts(cells, Vector3(3.37, 0.36, -2.85), Vector3(3.37, 0.28, -2.85)), "the paper shelf casts a shadow")
		expect(not _casts(cells, Vector3(3.71, 0.05, -2.95), Vector3(3.09, 0.05, -2.95)), "light travels between printer stand feet")
		expect(_casts(cells, Vector3(5.13, 1.145, -4.71), Vector3(5.13, 1.145, -4.79)), "the monitor casts a shadow")
		expect(_casts(cells, Vector3(4.65, 0.80, -4.24), Vector3(4.65, 0.70, -4.24)), "the desk casts a shadow")
		expect(not _casts(cells, Vector3(4.81, 0.30, -4.18), Vector3(4.81, 0.30, -4.90)), "light reaches under the desk")
	if room == "Bath":
		expect(_casts(cells, Vector3(0.86, 0.37, -4.49), Vector3(0.86, 0.06, -4.49)), "the tub floor casts a shadow")
		expect(not _casts(cells, Vector3(0.86, 0.86, -4.25), Vector3(0.86, 0.31, -4.25)), "the bath stays hollow")
		expect(not _casts(cells, Vector3(0.50, 0.085, -4.21), Vector3(1.29, 0.085, -4.21)), "light reaches below the tub")
		expect(_casts(cells, Vector3(1.72, 0.39, -4.63), Vector3(1.72, 0.21, -4.63)), "the stool seat blocks light")
		expect(not _casts(cells, Vector3(1.72, 0.06, -4.87), Vector3(1.72, 0.06, -4.37)), "light passes between the stool legs")
		expect(_casts(cells, Vector3(2.44, 1.46, -4.89), Vector3(2.44, 1.28, -4.89)), "the bottle shelf casts a shadow")
		var at := BathParts.BASIN
		expect(_casts(cells, at * Vector3(0.29, 0.89, 0.21), at * Vector3(0.29, 0.79, 0.21)), "the stone counter casts a shadow")
		expect(_casts(cells, at * Vector3(0.11, 0.24, 0.18), at * Vector3(0.11, 0.14, 0.18)), "the washstand shelf casts a shadow")
		expect(not _casts(cells, at * Vector3(0.11, 0.11, 0.50), at * Vector3(0.11, 0.11, 0.01)), "light passes under the washstand")
	if room == "Living":
		var living: Script = load("res://src/house/rooms/living.gd")
		for id: StringName in [&"sofa", &"armchair"]:
			var frame: Transform3D = living.place(id)
			expect(_casts(cells, frame * Vector3(0.045, 0.56, -0.11), frame * Vector3(0.045, 0.40, -0.11)), "%s seat casts a shadow" % id)
			expect(not _casts(cells, frame * Vector3(0.045, 0.10, 0.49), frame * Vector3(0.045, 0.10, -0.49)), "light passes under the %s" % id)
		var pot: Transform3D = living.place(&"monstera")
		expect(_casts(cells, pot * Vector3(0.06, 0.18, -0.23), pot * Vector3(0.06, 0.18, 0)), "the planter casts a shadow")
	elif room == "Kitchen":
		var edge := KitchenPlaces.TABLE + Vector3(0.289, 0.744, 0.105)
		expect(_casts(cells, edge + Vector3.UP * 0.04, edge - Vector3.UP * 0.06), "the round table casts a shadow")
		for chair: Array in KitchenPlaces.CHAIRS:
			var at := Kit.put(chair[0], 0, chair[1], chair[2]) * Kit.put(0.0, 0.442, 0.121, 0.0, 12.0)
			expect(_casts(cells, at * Vector3(0.023, 0.19, -0.05), at * Vector3(0.023, 0.19, 0.05)), "the spindle casts a shadow")
			expect(not _casts(cells, at * Vector3(0, 0.19, -0.05), at * Vector3(0, 0.19, 0.05)), "light passes between the spindles")
		for stool: Array in KitchenPlaces.STOOLS:
			var centre := Vector3(stool[0], 0.716, stool[1])
			expect(_casts(cells, centre + Vector3(0.045, 0.04, 0), centre + Vector3(0.045, -0.04, 0)), "the stool casts a shadow")
		var bar := KitchenPlaces.BAR * Vector3(0.15, KitchenPlaces.BAR_TOP, 0.24)
		expect(_casts(cells, bar + Vector3.UP * 0.04, bar - Vector3.UP * 0.04), "the bar overhang casts a shadow")
		var radio := KitchenPlaces.SHELF * Vector3(0.24, KitchenPlaces.BOARDS[3] + 0.083, 0.15)
		expect(_casts(cells, radio + Vector3.BACK * 0.11, radio), "the radio cabinet casts a shadow")
	elif room == "Hall":
		var console := HallParts.CONSOLE
		expect(_casts(cells, console * Vector3(0.12, 0.83, 0.21), console * Vector3(0.12, 0.74, 0.21)), "console top casts a shadow")
		expect(not _casts(cells, console * Vector3(0.12, 0.40, 0.32), console * Vector3(0.12, 0.40, 0.02)), "space above the shelf stays open")
		expect(_casts(cells, HallParts.CHEST * Vector3(0.08, 0.33, 0.32), HallParts.CHEST * Vector3(0.08, 0.33, 0.21)), "chest front casts a shadow")
		for x: float in [-0.34, 0.20, 0.47]:
			var rail := HallParts.COATS
			expect(_casts(cells, rail * Vector3(x, 1.21, 0.43), rail * Vector3(x, 1.21, 0.045)), "the item at %.2f on the coat rail casts a shadow" % x)


## Count the actual room cells after the static meshes have been batched.
## Each triangle is counted once here, before culling and the lamps' passes.
func _geometry() -> void:
	# The shell is batched separately from the furniture. Trace through
	# an open pane and its meeting stile on each side of the house.
	var shell: Array[MeshInstance3D] = []
	var triangles := 0
	for child in World.house.get_children():
		if not child is MeshInstance3D or not String(child.name).begins_with("RoomShadow"): continue
		var mesh := child.mesh as ArrayMesh
		if mesh == null: continue
		shell.append(child)
		for part in mesh.get_surface_count():
			var count := mesh.surface_get_array_index_len(part)
			triangles += (count if count > 0 else mesh.surface_get_array_len(part)) / 3
	print("GEOMETRY Shell static shadow cells %d triangles %d" % [shell.size(), triangles])
	for key: StringName in Plan.OPENINGS:
		var o: Dictionary = Plan.OPENINGS[key]
		if o.kind != "window": continue
		var opening := Shell.frame(o)
		var height: float = lerpf(o.sill, o.head, 0.22)
		var panel := Vector3(Shell.width(o) * 0.15, height, 0)
		var stile := Vector3(0.014, height, 0)
		expect(not _casts(shell, opening * panel, opening * (panel + Vector3.FORWARD * 0.27)), "light passes through %s" % key)
		expect(_casts(shell, opening * stile, opening * (stile + Vector3.FORWARD * 0.27)), "the meeting stile shades %s" % key)
	for room in ["Kitchen", "Living", "Hall", "Bedroom", "Office", "Bath", "Utility"]:
		var cells: Array[MeshInstance3D] = []
		var faces := 0
		var largest: Array[Array] = []
		var root := World.house.get_node(room)
		for part: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
			if not part.is_visible_in_tree() or not part.mesh is ArrayMesh: continue
			var mesh := part.mesh as ArrayMesh
			var count := 0
			for s in mesh.get_surface_count():
				var indices := mesh.surface_get_array_index_len(s)
				count += (indices if indices > 0 else mesh.surface_get_array_len(s)) / 3
			if part.get_parent() == root and String(part.name).begins_with("RoomShadow"):
				cells.append(part)
				faces += count
			elif part.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
				largest.append([count, root.get_path_to(part)])
		largest.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
		print("GEOMETRY %s static shadow cells %d triangles %d, largest visible meshes %s" % [room, cells.size(), faces, largest.slice(0, 8)])
		expect(not cells.is_empty() and faces > 0, "%s has batched shadows" % room)
		_check_shadows(room, cells)


func go() -> void:
	if not expect(DisplayServer.get_name() != "headless", "interiors require a renderer"): return
	var views := World.arg("views", ",".join(VIEWS.keys())).split(",", false)
	await get_tree().physics_frame
	_check_contacts(views)
	_check_surfaces(views)
	if World.args.has("geometry"): _geometry()
	var width := int(World.arg("width", "960"))
	for h in World.arg("hours", "10").split(",", false):
		var prefix := "%s_%s_" % [World.arg("pass", "home").validate_filename(), h.validate_filename()]
		var tiles: Array[Image] = []
		World.clock.set_time(float(h))
		await World.light.settle()
		if views.has("lampstand"): await _check_entry_light()
		await _check_room_lights(views)
		for id in views:
			if not VIEWS.has(id):
				expect(false, "unknown view " + id)
				continue
			var v: Array = VIEWS[id]
			var path: String = OPEN_DOORS.get(id, "")
			if not path.is_empty(): await _appliance(path, true)
			var original := {}
			for leaf: String in OPEN_LEAVES.get(id, []):
				original[leaf] = (World.house.get_node(leaf) as Leaf).amount
				await _position_leaf(leaf, true)
			if id == "lapcover": await _position_leaf("Office/OfficePiece1/LaptopLid", false)
			look(v[0], v[1], v[2])
			await wait(24)
			if id == "standing": _check_lamp(&"floor_lamp", World.clock.hour)
			if id == "tablelamp": _check_lamp(&"table_lamp", World.clock.hour)
			if id == "fireplace": _check_fire()
			var frame := await picture(width)
			if id == "anglepoise" and is_equal_approx(float(h), 17.0):
				# Sample the bare wall on the right of the articulated arm, above
				# and below the shade. A flipped projector lights the ceiling.
				var column := roundi(frame.get_width() * 0.70)
				var upper := frame.get_pixel(column, roundi(frame.get_height() * 0.11)).get_luminance()
				var lower := frame.get_pixel(column, roundi(frame.get_height() * 0.53)).get_luminance()
				expect(lower > upper, "the desk lamp throws its light downwards")
			if id == "tissue" and PaperRoll.now != null:
				# The exposed side of the strip used to face into the wall.
				# Compare it to the roll, so the check adapts to the time of day.
				var x := roundi(frame.get_width() * 0.49)
				var roll := frame.get_pixel(x, roundi(frame.get_height() * 0.20)).get_luminance()
				var strip := frame.get_pixel(x, roundi(frame.get_height() * 0.37)).get_luminance()
				expect(strip > 0.60 * roll, "the loose paper receives the bathroom light")
			if id == "lapcover": await _position_leaf("Office/OfficePiece1/LaptopLid", true)
			for leaf: String in original:
				await _position_leaf(leaf, false)
				# The left wardrobe door normally rests a little open.
				if original[leaf] > 0.001: (World.house.get_node(leaf) as Leaf).place(original[leaf])
			if not path.is_empty(): await _appliance(path, false)
			expect(frame.save_jpg(dir.path_join(prefix + id + ".jpg"), 0.95) == OK, prefix + id)
			frame.resize(480, 480 * frame.get_height() / frame.get_width(), Image.INTERPOLATE_LANCZOS)
			expect(_has_detail(frame), prefix + id + " has visible contrast")
			tiles.append(frame)
			if World.args.has("measure") and id in ["living", "kitchen", "bed", "office", "basin", "utility"]:
				await perf(prefix + id, 2.0)
		paste(prefix + "sheet", tiles, 2)
	# A moving lid can dislodge the loose props. Exercise it only after
	# recording the last view, leaving every comparison at its original pose.
	if views.has("trunk"):
		await _position_leaf("Hall/Chest/ChestLid", true)
		await _position_leaf("Hall/Chest/ChestLid", false)
