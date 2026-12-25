@php
    [$title, $instruction, $pending] = match ($locale) {
        'en' => ['Download the app', 'Open the app and scan the QR code on your table.', 'Store links are not available yet.'],
        'ru' => ['Скачать приложение', 'Откройте приложение и отсканируйте QR-код на столике.', 'Ссылки на магазины пока недоступны.'],
        default => ['Tətbiqi yüklə', 'Tətbiqi açıb masanızdakı QR kodu skan edin.', 'Mağaza keçidləri hələ hazır deyil.'],
    };
@endphp
<!doctype html>
<html lang="{{ $locale }}">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <meta name="referrer" content="no-referrer">
    <title>{{ config('app.name') }} · {{ $title }}</title>
    <style>
        body { margin: 0; background: #f7f8f2; color: #173a30; font: 1.1rem/1.55 system-ui,sans-serif; }
        main { max-width: 26rem; margin: 12vh auto; padding: 1.5rem; text-align: center; }
        strong { color: #125c45; font-size: 1.4rem; }
        h1 { line-height: 1.2; }
        a { display: block; padding: 1rem; margin-top: .8rem; border-radius: 1rem; background: #125c45; color: white; font-weight: 600; }
    </style>
</head>
<body>
    <main>
        <strong>{{ config('app.name') }}</strong>
        <h1>{{ $title }}</h1>
        <p>{{ $instruction }}</p>
        @forelse ($stores as $store => $url)
            <a href="{{ $url }}" rel="noreferrer noopener">{{ $store }}</a>
        @empty
            <p>{{ $pending }}</p>
        @endforelse
    </main>
</body>
</html>
