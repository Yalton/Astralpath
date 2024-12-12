extends Control
class_name ShrineShop

signal items_purchased_signal(items: Array[InventoryItemPD])
signal purchase_failed
signal close_requested

@export var lira_amount: int = 0

# Shop UI Elements
@onready var shop_window = $ShopWindow
@onready var shop_container = $ShopWindow/ShopContainer
@onready var tab_container = $ShopWindow/ShopContainer/VBoxContainer/TabMarginBox/VBoxContainer/ShopTabContainer
@onready var cart_total_label = $ShopWindow/ShopContainer/VBoxContainer/TabMarginBox/VBoxContainer/ShopBottomNav/PageControls/HBoxContainer/HBoxContainer2/Balance_Label
@onready var purchase_button = $ShopWindow/ShopContainer/VBoxContainer/TabMarginBox/VBoxContainer/ShopBottomNav/PageControls/CenterContainer/PurchaseButton
@onready var balance_label = $ShopWindow/ShopContainer/MoneyAmountContainer/MoneyLabelContainer/MoneyLabel
@onready var close_button = $ShopWindow/ShopContainer/TitleContainer/CloseShopButton

# Shop Tabs
@onready var weapons_tab = $ShopWindow/ShopContainer/VBoxContainer/TabMarginBox/VBoxContainer/ShopTabContainer/Weapons/Container/Grid
@onready var tools_tab = $ShopWindow/ShopContainer/VBoxContainer/TabMarginBox/VBoxContainer/ShopTabContainer/Tools/Container/Grid
@onready var consumable_tab = $ShopWindow/ShopContainer/VBoxContainer/TabMarginBox/VBoxContainer/ShopTabContainer/Consumable/Container/Grid
@onready var special_tab = $ShopWindow/ShopContainer/VBoxContainer/TabMarginBox/VBoxContainer/ShopTabContainer/Special/Container/Grid
@onready var misc_tab = $ShopWindow/ShopContainer/VBoxContainer/TabMarginBox/VBoxContainer/ShopTabContainer/Misc/Container/Grid

var cart_total: int = 0
var cart_items: Dictionary = {}

func _ready() -> void:
	connect_signals()
	update_lira_and_balance()
	populate_shop_tabs()

func connect_signals() -> void:
	purchase_button.pressed.connect(_on_purchase_button_pressed)
	close_button.pressed.connect(_on_close_button_pressed)

func _on_purchase_button_pressed() -> void:
	if cart_total > lira_amount:
		emit_signal("purchase_failed")
		flash_red(balance_label)
		flash_red(cart_total_label)
	else:
		lira_amount -= cart_total
		balance_label.text = "₺ " + str(lira_amount)
		var purchased_items: Array[InventoryItemPD] = []
		for item in cart_items:
			for i in range(cart_items[item]):
				purchased_items.append(item)
		
		items_purchased_signal.emit(purchased_items)
		clear_cart()

func _on_close_button_pressed() -> void:
	close_requested.emit()
	hide()

func add_lira(amount: int) -> void:
	lira_amount += amount
	update_lira_and_balance()

func set_lira_amount(amount: int) -> void:
	lira_amount = amount
	update_lira_and_balance()

func update_lira_and_balance() -> void:
	balance_label.text = "₺ " + str(lira_amount)

func update_cart_total() -> void:
	cart_total = 0
	for item in cart_items:
		cart_total += item.price * cart_items[item]
	
	cart_total_label.text = " ₺ " + str(cart_total)

func clear_cart() -> void:
	cart_items.clear()
	cart_total = 0
	update_cart_total()
	for tab in [weapons_tab, tools_tab, consumable_tab, special_tab, misc_tab]:
		for child in tab.get_children():
			if child.has_method("update_item_count_display"):
				child.des_item_count = 0
				child.update_item_count_display()

func flash_red(label: Control) -> void:
	var tween = create_tween()
	tween.tween_property(label, "modulate", Color.RED, 0.1)
	tween.tween_property(label, "modulate", Color.WHITE, 0.1)
	tween.tween_property(label, "modulate", Color.RED, 0.1)
	tween.tween_property(label, "modulate", Color.WHITE, 0.1)

func _on_item_count_changed(item: InventoryItemPD, count: int, _price: int) -> void:
	if count > 0:
		cart_items[item] = count
	else:
		cart_items.erase(item)
	
	update_cart_total()
	
func populate_shop_tabs() -> void:
	populate_tab(weapons_tab, "Weapon")
	populate_tab(tools_tab, "Tool")
	populate_tab(consumable_tab, "Consumable")
	populate_tab(special_tab, "Special")
	populate_tab(misc_tab, "Misc")

func populate_tab(tab: GridContainer, category: String) -> void:
	var items = Registry.get_items_by_category(category)
	var item_display_scene = preload("res://Prefabs/UI/Shop_Item_Container.tscn")
	
	# Clear existing children
	for child in tab.get_children():
		child.queue_free()
	
	# Populate up to 8 slots
	for i in range(8):
		var item_display = item_display_scene.instantiate()
		tab.add_child(item_display)
		
		if i < items.size():
			item_display.add_item(items[i])
			item_display.show_full_container()
			item_display.connect("item_count_changed", _on_item_count_changed)
		else:
			item_display.shop_item = null
			item_display.show_empty_container()
