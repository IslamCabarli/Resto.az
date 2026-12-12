<?php

namespace Database\Seeders;

/**
 * Entirely fictional local fixtures, not restaurant partners or verified venues.
 * Coordinates only place the demo in Baku; addresses are explicitly invented.
 */
final class RestaurantDemoCatalog
{
    public const LOCALES = ['az', 'en', 'ru'];

    public static function restaurants(): array
    {
        $venues = [
            ['demo-nar-bagi', 40.3667, 49.8372, ['Demo Nar Bağı', 'Demo Pomegranate Garden', 'Демо Гранатовый сад']],
            ['demo-xezer-sufresi', 40.3735, 49.8540, ['Demo Xəzər Süfrəsi', 'Demo Caspian Table', 'Демо Каспийский стол']],
            ['demo-kulek-metbexi', 40.3862, 49.8680, ['Demo Külək Mətbəxi', 'Demo Wind Kitchen', 'Демо Кухня ветра']],
            ['demo-sahil-ocaqi', 40.3924, 49.8821, ['Demo Sahil Ocağı', 'Demo Shore Hearth', 'Демо Береговой очаг']],
            ['demo-badam-heyeti', 40.4010, 49.8516, ['Demo Badam Həyəti', 'Demo Almond Courtyard', 'Демо Миндальный двор']],
        ];

        $restaurants = [];
        foreach ($venues as $index => [$slug, $lat, $lng, $names]) {
            $number = $index + 1;
            $restaurants[] = [
                'slug' => $slug,
                'lat' => $lat,
                'lng' => $lng,
                // Synthetic source fixtures only: never send SMS or log these values.
                'phone' => '+99450000010'.$number,
                'staff_name' => 'Demo kitchen '.$number,
                'price_offset_minor' => $index * 50,
                'translations' => [
                    'az' => [
                        'name' => $names[0],
                        'description' => 'Yalnız yerli sınaq üçün uydurma Bakı restoranı. Real məkan və ya tərəfdaş deyil.',
                        'address' => 'Bakı, uydurma Demo küçəsi '.$number.' (real ünvan deyil)',
                    ],
                    'en' => [
                        'name' => $names[1],
                        'description' => 'A fictional Baku restaurant for local testing only. Not a real venue or partner.',
                        'address' => 'Baku, invented Demo Street '.$number.' (not a real address)',
                    ],
                    'ru' => [
                        'name' => $names[2],
                        'description' => 'Вымышленный ресторан Баку только для локального тестирования. Не реальное заведение и не партнёр.',
                        'address' => 'Баку, вымышленная улица Демо '.$number.' (не настоящий адрес)',
                    ],
                ],
            ];
        }

        return $restaurants;
    }

    public static function cuisine(): array
    {
        return [
            'code' => 'demo-azerbaijani',
            'translations' => [
                'az' => 'Azərbaycan mətbəxi (demo)',
                'en' => 'Azerbaijani cuisine (demo)',
                'ru' => 'Азербайджанская кухня (демо)',
            ],
        ];
    }

    public static function categories(int $priceOffsetMinor): array
    {
        // Seven dishes per kind, including an unavailable dish in every category.
        $groups = [
            'starter' => [
                'names' => ['Başlanğıclar', 'Starters', 'Закуски'],
                'items' => [
                    [451, ['Göyərti salatı', 'Herb salad', 'Салат из зелени'], ['Təzə göyərti və limon sousu.', 'Fresh herbs with lemon dressing.', 'Свежая зелень с лимонной заправкой.']],
                    [550, ['Badımcan əzməsi', 'Aubergine spread', 'Паста из баклажанов'], ['Bişmiş badımcan və sarımsaq.', 'Roasted aubergine with garlic.', 'Запечённый баклажан с чесноком.']],
                    [625, ['Qatıq və xiyar', 'Yoghurt and cucumber', 'Йогурт с огурцом'], ['Qatıq, xiyar və quru nanə.', 'Yoghurt, cucumber and dried mint.', 'Йогурт, огурец и сушёная мята.']],
                    [700, ['Pendir boşqabı', 'Cheese plate', 'Сырная тарелка'], ['Ağ pendir və mövsüm göyərtisi.', 'White cheese with seasonal herbs.', 'Белый сыр с сезонной зеленью.']],
                    [775, ['Mərci şorbası', 'Lentil soup', 'Чечевичный суп'], ['Qırmızı mərci və tərəvəz bulyonu.', 'Red lentils in vegetable broth.', 'Красная чечевица в овощном бульоне.']],
                    [850, ['Göbələk qəlyanaltısı', 'Mushroom starter', 'Грибная закуска'], ['Tavada bişmiş göbələk və soğan.', 'Pan-cooked mushrooms and onion.', 'Грибы с луком на сковороде.']],
                    [925, ['Balqabaq salatı', 'Pumpkin salad', 'Салат из тыквы'], ['Bişmiş balqabaq və göyərti.', 'Roasted pumpkin with herbs.', 'Запечённая тыква с зеленью.']],
                ],
            ],
            'main' => [
                'names' => ['Əsas yeməklər', 'Main courses', 'Основные блюда'],
                'items' => [
                    [1251, ['Toyuq plovu', 'Chicken pilaf', 'Плов с курицей'], ['Düyü, toyuq və zəfəran dəmləməsi.', 'Rice, chicken and saffron infusion.', 'Рис, курица и настой шафрана.']],
                    [1450, ['Tərəvəz dolması', 'Vegetable dolma', 'Овощная долма'], ['Düyü ilə doldurulmuş mövsüm tərəvəzləri.', 'Seasonal vegetables stuffed with rice.', 'Сезонные овощи с рисовой начинкой.']],
                    [1675, ['Mal əti qovurması', 'Beef stew', 'Тушёная говядина'], ['Mal əti, kartof və pomidor.', 'Beef, potato and tomato.', 'Говядина, картофель и помидор.']],
                    [1900, ['Sobada balıq', 'Oven-baked fish', 'Рыба в духовке'], ['Limon və göyərti ilə bişmiş balıq.', 'Fish baked with lemon and herbs.', 'Рыба, запечённая с лимоном и зеленью.']],
                    [2125, ['Quzu kababı', 'Lamb kebab', 'Шашлык из баранины'], ['Qril quzu əti və tərəvəz qarniri.', 'Grilled lamb with a vegetable side.', 'Баранина на гриле с овощным гарниром.']],
                    [1350, ['Göbələkli düyü', 'Mushroom rice', 'Рис с грибами'], ['Düyü, göbələk və soğan.', 'Rice with mushrooms and onion.', 'Рис с грибами и луком.']],
                    [1575, ['Toyuq kotleti', 'Chicken cutlet', 'Куриная котлета'], ['Toyuq kotleti və kartof püresi.', 'Chicken cutlet with mashed potato.', 'Куриная котлета с картофельным пюре.']],
                ],
            ],
            'drink' => [
                'names' => ['İçkilər', 'Drinks', 'Напитки'],
                'items' => [
                    [201, ['Qara çay', 'Black tea', 'Чёрный чай'], ['Dəmlənmiş qara çay, bir fincan.', 'Brewed black tea, one cup.', 'Заваренный чёрный чай, одна чашка.']],
                    [275, ['Nanəli çay', 'Mint tea', 'Мятный чай'], ['Təzə nanə ilə dəmlənmiş çay.', 'Tea brewed with fresh mint.', 'Чай со свежей мятой.']],
                    [350, ['Ayran', 'Ayran', 'Айран'], ['Qatıq, su və bir çimdik duz.', 'Yoghurt, water and a pinch of salt.', 'Йогурт, вода и щепотка соли.']],
                    [425, ['Limonlu su', 'Lemon water', 'Вода с лимоном'], ['Limon dilimləri ilə içməli su.', 'Drinking water with lemon slices.', 'Питьевая вода с дольками лимона.']],
                    [500, ['Nar kompotu', 'Pomegranate compote', 'Гранатовый компот'], ['Nardan hazırlanmış meyvə içkisi.', 'A fruit drink made with pomegranate.', 'Фруктовый напиток из граната.']],
                    [575, ['Alma kompotu', 'Apple compote', 'Яблочный компот'], ['Alma və darçından hazırlanmış içki.', 'A drink made with apple and cinnamon.', 'Напиток из яблок с корицей.']],
                    [650, ['Giləmeyvə içkisi', 'Berry drink', 'Ягодный напиток'], ['Qarışıq giləmeyvələrdən sərin içki.', 'A cool drink made with mixed berries.', 'Прохладный напиток из смеси ягод.']],
                ],
            ],
            'dessert' => [
                'names' => ['Şirniyyatlar', 'Desserts', 'Десерты'],
                'items' => [
                    [475, ['Südlü düyü', 'Rice pudding', 'Рисовый пудинг'], ['Südlə bişmiş düyü və darçın.', 'Rice cooked in milk with cinnamon.', 'Рис на молоке с корицей.']],
                    [550, ['Almalı piroq', 'Apple pie', 'Яблочный пирог'], ['Alma içlikli piroq dilimi.', 'A slice of pie with apple filling.', 'Кусочек пирога с яблочной начинкой.']],
                    [625, ['Bal tortu', 'Honey cake', 'Медовый торт'], ['Bal qatları və yüngül krem.', 'Honey cake layers with a light cream.', 'Медовые коржи с лёгким кремом.']],
                    [700, ['Qozlu paxlava', 'Walnut baklava', 'Пахлава с грецким орехом'], ['Qoz içliyi və şərbətlə qatlı xəmir.', 'Layered pastry with walnuts and syrup.', 'Слоёное тесто с орехами и сиропом.']],
                    [775, ['Şokoladlı keks', 'Chocolate cake', 'Шоколадный кекс'], ['Kakao ilə hazırlanmış yumşaq keks.', 'A soft cake made with cocoa.', 'Мягкий кекс с какао.']],
                    [850, ['Meyvə boşqabı', 'Fruit plate', 'Фруктовая тарелка'], ['Dilimlənmiş mövsüm meyvələri.', 'Sliced seasonal fruit.', 'Нарезанные сезонные фрукты.']],
                    [925, ['Armud deserti', 'Pear dessert', 'Грушевый десерт'], ['Darçınla bişmiş armud dilimləri.', 'Pear slices baked with cinnamon.', 'Дольки груши, запечённые с корицей.']],
                ],
            ],
        ];

        $categories = [];
        foreach ($groups as $kind => $group) {
            $items = [];
            foreach ($group['items'] as $index => [$price, $names, $descriptions]) {
                $translations = [];
                foreach (self::LOCALES as $localeIndex => $locale) {
                    $translations[$locale] = ['name' => $names[$localeIndex], 'description' => $descriptions[$localeIndex]];
                }
                $items[] = [
                    'sort' => $index + 1,
                    'price_minor' => $price + $priceOffsetMinor,
                    'is_available' => $index !== 6,
                    'translations' => $translations,
                ];
            }
            $categories[] = [
                'kind' => $kind,
                'sort' => count($categories) + 1,
                'translations' => array_combine(self::LOCALES, $group['names']),
                'items' => $items,
            ];
        }

        return $categories;
    }
}
