# YZ desteğiyle oluşturuldu. Ekip tarafından incelenecek ve değiştirilecek.
#
# QrCode: harici kütüphane ya da internet bağlantısı olmadan gerçek, taranabilir
# QR kod (Byte modu, Hata Düzeltme Seviyesi L, Sürüm 1–3) üretir.
# En fazla 53 baytlık metni (ör. oda kodu veya bağlantı) 21x21 / 25x25 / 29x29 matris olarak çizer.
class_name QrCode
extends RefCounted

# Sürüm -> [boyut, veri kod sözcüğü sayısı, ECC kod sözcüğü sayısı, hizalama merkezi]
const VERSIONS := {
	1: {"size": 21, "data_cw": 19, "ecc_cw": 7, "align": []},
	2: {"size": 25, "data_cw": 34, "ecc_cw": 10, "align": [6, 18]},
	3: {"size": 29, "data_cw": 55, "ecc_cw": 15, "align": [6, 22]},
}

# Format bilgisi (ECC L = 01, Maske 0 = 000 -> BCH(15,5) + XOR 101010000010010)
const FORMAT_L_MASK0 := 0x77C4

static var _gf_exp: PackedInt32Array = PackedInt32Array()
static var _gf_log: PackedInt32Array = PackedInt32Array()


static func _init_gf() -> void:
	if _gf_exp.size() == 512:
		return
	_gf_exp.resize(512)
	_gf_log.resize(256)
	var x := 1
	for i in 255:
		_gf_exp[i] = x
		_gf_log[x] = i
		x <<= 1
		if (x & 0x100) != 0:
			x ^= 0x11D
	for i in range(255, 512):
		_gf_exp[i] = _gf_exp[i - 255]


static func _gf_mul(a: int, b: int) -> int:
	if a == 0 or b == 0:
		return 0
	return _gf_exp[_gf_log[a] + _gf_log[b]]


static func _rs_generator(degree: int) -> Array[int]:
	var poly: Array[int] = [1]
	for i in degree:
		var next_poly: Array[int] = []
		next_poly.resize(poly.size() + 1)
		next_poly.fill(0)
		var root := _gf_exp[i]
		for j in poly.size():
			next_poly[j] ^= poly[j]
			next_poly[j + 1] ^= _gf_mul(poly[j], root)
		poly = next_poly
	return poly


static func _rs_encode(data: Array[int], ecc_count: int) -> Array[int]:
	_init_gf()
	var gen := _rs_generator(ecc_count)
	var ecc: Array[int] = []
	ecc.resize(ecc_count)
	ecc.fill(0)
	for byte_val in data:
		var factor := byte_val ^ ecc[0]
		ecc.remove_at(0)
		ecc.append(0)
		for i in ecc_count:
			ecc[i] ^= _gf_mul(gen[i + 1], factor)
	return ecc


static func _append_bits(bits: Array[int], val: int, count: int) -> void:
	for i in range(count - 1, -1, -1):
		bits.append((val >> i) & 1)


static func _choose_version(byte_len: int) -> int:
	for v in [1, 2, 3]:
		# Byte modu: 4 bit mod + 8 bit uzunluk + 8*byte_len + 4 bit sonlandırıcı (en fazla)
		if byte_len + 2 <= int(VERSIONS[v]["data_cw"]):
			return v
	return 3


## Verilen metin için 0/1 değerlerinden oluşan kare matris döndürür.
## Her eleman 0 (beyaz) veya 1 (siyah).
static func encode_matrix(text: String) -> Array:
	var bytes := text.to_utf8_buffer()
	var version := _choose_version(bytes.size())
	var spec: Dictionary = VERSIONS[version]
	var size: int = spec["size"]
	var data_cw: int = spec["data_cw"]
	var ecc_cw: int = spec["ecc_cw"]
	var max_bytes := data_cw - 2
	if bytes.size() > max_bytes:
		bytes = bytes.slice(0, max_bytes)

	var bits: Array[int] = []
	_append_bits(bits, 0b0100, 4) # Byte mode
	_append_bits(bits, bytes.size(), 8)
	for b in bytes:
		_append_bits(bits, int(b), 8)
	var total_data_bits := data_cw * 8
	var terminator := mini(4, total_data_bits - bits.size())
	for i in terminator:
		bits.append(0)
	while bits.size() % 8 != 0:
		bits.append(0)
	var data: Array[int] = []
	for i in range(0, bits.size(), 8):
		var v := 0
		for j in 8:
			v = (v << 1) | bits[i + j]
		data.append(v)
	var pads := [0xEC, 0x11]
	var pi := 0
	while data.size() < data_cw:
		data.append(pads[pi % 2])
		pi += 1

	var ecc := _rs_encode(data, ecc_cw)
	var all_cw: Array[int] = []
	all_cw.append_array(data)
	all_cw.append_array(ecc)
	var stream: Array[int] = []
	for cw in all_cw:
		_append_bits(stream, cw, 8)

	var matrix: Array = []
	var reserved: Array = []
	for y in size:
		var row: Array = []
		var rrow: Array = []
		row.resize(size)
		rrow.resize(size)
		row.fill(0)
		rrow.fill(false)
		matrix.append(row)
		reserved.append(rrow)

	# Bulucu desenleri (3 köşe)
	for origin in [Vector2i(0, 0), Vector2i(size - 7, 0), Vector2i(0, size - 7)]:
		_place_finder(matrix, reserved, origin.x, origin.y, size)

	# Hizalama deseni (Sürüm 2 ve 3)
	var align: Array = spec["align"]
	if align.size() >= 2:
		var ac := int(align[1])
		_place_alignment(matrix, reserved, ac, ac)

	# Zamanlama desenleri
	for i in range(8, size - 8):
		var dark := 1 if (i % 2 == 0) else 0
		matrix[6][i] = dark
		reserved[6][i] = true
		matrix[i][6] = dark
		reserved[i][6] = true

	# Koyu modül
	matrix[size - 8][8] = 1
	reserved[size - 8][8] = true

	# Format bilgisi alanlarını rezerve et
	for i in 9:
		reserved[8][i] = true
		reserved[i][8] = true
	for i in range(size - 8, size):
		reserved[8][i] = true
	for i in range(size - 7, size):
		reserved[i][8] = true

	# Veriyi zig-zag sırasıyla yerleştir + Maske 0: (r + c) % 2 == 0
	var bit_idx := 0
	var col := size - 1
	var going_up := true
	while col > 0:
		if col == 6:
			col -= 1
		var row_range := range(size - 1, -1, -1) if going_up else range(size)
		for row in row_range:
			for dx in [0, -1]:
				var c: int = col + int(dx)
				if reserved[row][c]:
					continue
				var bit := stream[bit_idx] if bit_idx < stream.size() else 0
				bit_idx += 1
				if (row + c) % 2 == 0:
					bit ^= 1
				matrix[row][c] = bit
		col -= 2
		going_up = not going_up

	_place_format(matrix, size, FORMAT_L_MASK0)
	return matrix


static func _place_finder(m: Array, res: Array, ox: int, oy: int, size: int) -> void:
	for dy in range(-1, 8):
		for dx in range(-1, 8):
			var x := ox + dx
			var y := oy + dy
			if x < 0 or y < 0 or x >= size or y >= size:
				continue
			res[y][x] = true
			if dx < 0 or dy < 0 or dx > 6 or dy > 6:
				m[y][x] = 0
			elif dx == 0 or dy == 0 or dx == 6 or dy == 6:
				m[y][x] = 1
			elif dx >= 2 and dx <= 4 and dy >= 2 and dy <= 4:
				m[y][x] = 1
			else:
				m[y][x] = 0


static func _place_alignment(m: Array, res: Array, cx: int, cy: int) -> void:
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			var x := cx + dx
			var y := cy + dy
			res[y][x] = true
			var dist := maxi(absi(dx), absi(dy))
			m[y][x] = 1 if (dist == 0 or dist == 2) else 0


static func _place_format(m: Array, size: int, fmt: int) -> void:
	# Bit 14 (MSB) -> Bit 0 (LSB)
	for i in 6:
		var b := (fmt >> i) & 1
		m[8][size - 1 - i] = b
		m[i][8] = b
	m[8][size - 7] = (fmt >> 6) & 1
	m[7][8] = (fmt >> 6) & 1
	m[8][size - 8] = (fmt >> 7) & 1
	m[8][7] = (fmt >> 7) & 1
	m[8][5] = (fmt >> 8) & 1
	m[size - 7][8] = (fmt >> 8) & 1
	for i in range(9, 15):
		var b := (fmt >> i) & 1
		m[8][14 - i] = b
		m[size - 15 + i][8] = b


## Verilen metinden doğrudan ImageTexture üretir (sessiz bölge / quiet zone dâhil).
static func make_texture(text: String, pixel_scale: int = 8, quiet: int = 3) -> ImageTexture:
	var mat := encode_matrix(text)
	var n := mat.size()
	var total := (n + quiet * 2) * pixel_scale
	var img := Image.create(total, total, false, Image.FORMAT_RGB8)
	img.fill(Color.WHITE)
	var ink := Color("#1a1410")
	for y in n:
		for x in n:
			if int(mat[y][x]) == 1:
				var rect := Rect2i((x + quiet) * pixel_scale, (y + quiet) * pixel_scale, pixel_scale, pixel_scale)
				img.fill_rect(rect, ink)
	return ImageTexture.create_from_image(img)
