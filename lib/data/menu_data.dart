import '../models/food_item.dart';

/// Sample data. Replace later with your real menu.
const categories = ['All', 'Meals', 'Snacks', 'Drinks'];

const menuItems = <FoodItem>[
  FoodItem(
    name: 'Chicken Adobo Rice',
    description: 'Garlic-soy chicken with steamed rice',
    price: 85,
    image: 'assets/images/chickenadoborice1.jpg',
    category: 'Meals',
    tag: 'Best seller',
  ),
  FoodItem(
    name: 'Pork Sisig Rice',
    description: 'Sizzling chopped pork, egg on top',
    price: 95,
    image: 'assets/images/porksisigrice1.jpg',
    category: 'Meals',
  ),
  FoodItem(
    name: 'Tapsilog',
    description: 'Beef tapa, garlic rice, fried egg',
    price: 90,
    image: 'assets/images/tapsilog1.jpg',
    category: 'Meals',
  ),
  FoodItem(
    name: 'Pancit Canton',
    description: 'Stir-fried noodles with vegetables',
    price: 55,
    image: 'assets/images/pancitcanton1.jpg',
    category: 'Meals',
  ),
  FoodItem(
    name: 'Siomai (4 pcs)',
    description: 'Steamed pork dumplings with chili',
    price: 40,
    image: 'assets/images/siomai.jpg',
    category: 'Snacks',
    tag: 'New',
  ),
  FoodItem(
    name: 'Banana Cue',
    description: 'Caramelized saba banana on a stick',
    price: 20,
    image: 'assets/images/bananacue.png',
    category: 'Snacks',
  ),
  FoodItem(
    name: 'French Fries',
    description: 'Crispy, with ketchup',
    price: 45,
    image: 'assets/images/frenchfries.jpg',
    category: 'Snacks',
  ),
  FoodItem(
    name: 'Iced Tea',
    description: 'Cold, sweet, 16 oz',
    price: 30,
    image: 'assets/images/icedtea.jpg',
    category: 'Drinks',
  ),
  FoodItem(
    name: 'Calamansi Juice',
    description: 'Fresh-squeezed, lightly sweet',
    price: 30,
    image: 'assets/images/calamansi.jpg',
    category: 'Drinks',
  ),
  FoodItem(
    name: 'Bottled Water',
    description: '500 ml',
    price: 20,
    image: 'assets/images/bottledwater.jpg',
    category: 'Drinks',
  ),
];
