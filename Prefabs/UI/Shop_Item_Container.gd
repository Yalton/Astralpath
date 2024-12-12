extends Control

signal item_count_changed(item: InventoryItemPD, count: int, price: int)

@export var shop_item: InventoryItemPD
@export var des_item_count: int = 0


@onready var container: Control = $Container
@onready var item_title: Label = $Container/ItemTitle
@onready var item_price: Label = $Container/ItemPrice
@onready var item_image: TextureRect = $Container/ItemImage
@onready var item_description: Label = $Container/DescriptionContainer/DescriptionLabel
@onready var empty_container: Control = $EmptyContainer
@onready var minus_1: Button = $Container/Add_Sub_Items/Minus_1
@onready var item_count_label: Label = $Container/Add_Sub_Items/ItemCount
@onready var plus_1: Button = $Container/Add_Sub_Items/Plus_1

var price: int

func _ready() -> void:
	
	if shop_item:
		show_full_container()
		populate_item_data()
		setup_buttons()
		update_item_count_display()
	else:
		show_empty_container()

func add_item(added_item: InventoryItemPD) -> void:
	#print(self, "Adding Item  ", added_item.name)
	if added_item:
		shop_item = added_item
		price = shop_item.price
		show_full_container()
		populate_item_data()
		setup_buttons()
		update_item_count_display()
	else:
		show_empty_container()

func populate_item_data() -> void:
	if (shop_item):
		item_title.text = shop_item.name
		item_price.text = "₺ " + str(shop_item.price)
		item_description.text = shop_item.description
		item_image.texture = shop_item.icon # Assuming item_texture is a property of InventoryItemPD

func setup_buttons() -> void:
	minus_1.connect("pressed", Callable(self, "_on_minus_1_pressed"))
	plus_1.connect("pressed", Callable(self, "_on_plus_1_pressed"))

func _on_minus_1_pressed() -> void:
	if des_item_count > 0:
		des_item_count -= 1
		update_item_count_display()
		item_count_changed.emit(shop_item, des_item_count, price)


func _on_plus_1_pressed() -> void:
	des_item_count += 1
	update_item_count_display()
	item_count_changed.emit(shop_item, des_item_count, price)

func update_item_count_display() -> void:
	item_count_label.text = str(des_item_count)

func show_full_container() -> void:
	container.show()
	empty_container.hide()
	
func show_empty_container() -> void:
	container.hide()
	empty_container.show()
