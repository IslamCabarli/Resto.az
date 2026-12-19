<?php

namespace App\Services\Restaurants;

use BaconQrCode\Common\ErrorCorrectionLevel;
use BaconQrCode\Encoder\Encoder;
use RuntimeException;

/** A4, six cards per sheet. Only integer IDs enter the PDF text stream. */
final class TableQrPdf
{
    public function render(int $restaurant, #[\SensitiveParameter] array $tables, string $origin): string
    {
        if (! preg_match('~\Ahttps://([a-zA-Z0-9.-]{1,253})\z~', $origin, $host)
            || ! filter_var($host[1], FILTER_VALIDATE_DOMAIN, FILTER_FLAG_HOSTNAME)
            || str_ends_with($host[1], '.')) {
            throw new RuntimeException('Invalid QR origin.');
        }

        $objects = [1 => '<< /Type /Catalog /Pages 2 0 R >>', 2 => '', 3 => '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>'];
        $pages = [];
        foreach (array_chunk($tables, 6) as $sheet) {
            $images = $content = '';
            foreach ($sheet as $slot => $table) {
                $number = (int) $table->number;
                if ($number <= 0 || ! preg_match('/\A[a-zA-Z0-9._~-]{8,255}\z/', $table->qr_token)) {
                    throw new RuntimeException('Unprintable table.');
                }
                $objects[] = $this->image($origin.'/t/'.$table->qr_token);
                $images .= '/QR'.$slot.' '.count($objects).' 0 R ';
                $x = 54 + ($slot % 2) * 297;
                $y = 603 - intdiv($slot, 2) * 268;
                $content .= "q 190 0 0 190 $x $y cm /QR$slot Do Q\n";
                $content .= 'BT /F 14 Tf '.$x.' '.($y - 18)." Td (Resto #$restaurant  /  Masa $number) Tj ET\n";
            }
            $objects[] = $this->stream('', $content);
            $contents = count($objects);
            $objects[] = '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] '
                .'/Resources << /Font << /F 3 0 R >> /XObject << '.$images.'>> >> /Contents '.$contents.' 0 R >>';
            $pages[] = count($objects).' 0 R';
        }
        $objects[2] = '<< /Type /Pages /Count '.count($pages).' /Kids ['.implode(' ', $pages).'] >>';

        $pdf = "%PDF-1.4\n%\xE2\xE3\xCF\xD3\n";
        $size = count($objects) + 1;
        $index = "xref\n0 $size\n0000000000 65535 f \n";
        foreach ($objects as $id => $object) {
            $index .= sprintf("%010d 00000 n \n", strlen($pdf));
            $pdf .= "$id 0 obj\n$object\nendobj\n";
        }

        return $pdf.$index."trailer\n<< /Size $size /Root 1 0 R >>\nstartxref\n".strlen($pdf)."\n%%EOF\n";
    }

    private function image(#[\SensitiveParameter] string $url): string
    {
        $matrix = Encoder::encode($url, ErrorCorrectionLevel::M())->getMatrix();
        $width = $matrix->getWidth();
        $size = $width + 8;
        // One bit per module; PDF rows are byte-aligned. Leave four white
        // modules on all sides and disable interpolation when printed.
        $stride = intdiv($size + 7, 8);
        $bytes = str_repeat("\xff", $stride * $size);
        for ($y = 0; $y < $width; $y++) {
            for ($x = 0; $x < $width; $x++) {
                if ($matrix->get($x, $y) === 1) {
                    $at = ($y + 4) * $stride + intdiv($x + 4, 8);
                    $bytes[$at] = chr(ord($bytes[$at]) & ~(128 >> (($x + 4) % 8)));
                }
            }
        }

        return $this->stream("/Type /XObject /Subtype /Image /Width $size /Height $size /ColorSpace /DeviceGray /BitsPerComponent 1 /Interpolate false", $bytes);
    }

    private function stream(string $attributes, #[\SensitiveParameter] string $content): string
    {
        return '<< '.$attributes.' /Length '.strlen($content)." >>\nstream\n".$content."\nendstream";
    }
}
