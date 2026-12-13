class_name Iso
## Constantes de la grille isometrique 2:1 (losange 32x16, tuiles de 32x32 avec epaisseur).
## Les axes de la grille a l'ecran sont (2, 1) et (2, -1) (environ 26,57 degres).

const CELL := Vector2(32, 16)
const AXIS_X := Vector2(2, 1)
const AXIS_Y := Vector2(-2, 1)


## Centre ecran d'une cellule (cx, cy), cellule (0,0) centree sur l'origine.
static func cell_to_screen(cell: Vector2i) -> Vector2:
	return Vector2((cell.x - cell.y) * CELL.x * 0.5, (cell.x + cell.y) * CELL.y * 0.5)
