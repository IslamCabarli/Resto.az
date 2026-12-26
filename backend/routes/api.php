<?php

use App\Http\Controllers\AuthController;
use App\Http\Controllers\HealthController;
use App\Http\Controllers\MeController;
use App\Http\Controllers\OrderController;
use App\Http\Controllers\PaymentController;
use App\Http\Controllers\PushTokenController;
use App\Http\Controllers\RestaurantController;
use App\Http\Controllers\StaffMenuController;
use App\Http\Controllers\StaffOrderController;
use App\Http\Controllers\TableResolveController;
use App\Http\Middleware\SandboxPayments;
use Illuminate\Support\Facades\Route;

Route::get('/health', HealthController::class);
Route::middleware(SandboxPayments::class)->group(function (): void {
    Route::post('/webhooks/payment', [PaymentController::class, 'webhook'])->middleware('throttle:payment-notice');
    Route::middleware('auth:sanctum')->group(function (): void {
        Route::post('/orders/{orderId}/pay', [PaymentController::class, 'pay'])->middleware('throttle:payment-open');
        if (app()->environment('local', 'staging')) {
            Route::post('/dev/payments/{session_id}/complete', [PaymentController::class, 'complete'])->middleware('throttle:payment-open');
        }
    });
});

Route::post('/auth/otp/request', [AuthController::class, 'requestOtp']);
Route::post('/auth/otp/verify', [AuthController::class, 'verifyOtp']);

Route::middleware('auth:sanctum')->group(function (): void {
    Route::post('/auth/logout', [AuthController::class, 'logout']);
    Route::get('/me', [MeController::class, 'show']);
    Route::post('/me/push-token', [PushTokenController::class, 'store'])->middleware('throttle:push-device');
    Route::delete('/me/push-token', [PushTokenController::class, 'destroy'])->middleware('throttle:push-device');
    Route::get('/me/loyalty', [MeController::class, 'loyalty']);
    Route::get('/me/coupons', [MeController::class, 'coupons']);
    Route::patch('/me', [MeController::class, 'update']);
    Route::delete('/me', [MeController::class, 'destroy'])->middleware('throttle:account-delete');

    Route::get('/staff/menu', [StaffMenuController::class, 'index'])->middleware('throttle:staff-menu-read');
    Route::middleware('throttle:staff-menu-write')->group(function (): void {
        Route::post('/staff/menu/items', [StaffMenuController::class, 'store']);
        Route::patch('/staff/menu/items/{itemId}', [StaffMenuController::class, 'update']);
        Route::delete('/staff/menu/items/{itemId}', [StaffMenuController::class, 'destroy']);
    });
    Route::get('/staff/orders', [StaffOrderController::class, 'index'])->middleware('throttle:staff-order-read');
    Route::patch('/staff/orders/{orderId}/status', [StaffOrderController::class, 'update'])->middleware('throttle:staff-order-update');

    Route::post('/restaurants/{restaurantId}/reviews', [RestaurantController::class, 'storeReview']);
    Route::post('/orders/{orderId}/cancel', [OrderController::class, 'cancel'])->middleware('throttle:order-cancel');
    Route::post('/orders', [OrderController::class, 'store'])->middleware('throttle:order-create');
    Route::middleware('throttle:order-read')->group(function (): void {
        Route::get('/orders', [OrderController::class, 'index']);
        Route::get('/orders/{orderId}', [OrderController::class, 'show']);
    });
});

Route::get('/restaurants', [RestaurantController::class, 'index']);
Route::get('/restaurants/{restaurantId}', [RestaurantController::class, 'show']);
Route::get('/restaurants/{restaurantId}/menu', [RestaurantController::class, 'menu']);
Route::get('/restaurants/{restaurantId}/reviews', [RestaurantController::class, 'reviews']);
Route::get('/tables/resolve', TableResolveController::class);
