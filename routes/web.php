<?php

use Illuminate\Support\Facades\Route;

Route::get('/{path?}', function () {
    $flutterIndex = public_path('index.html');

    return is_file($flutterIndex)
        ? response()->file($flutterIndex)
        : view('welcome');
})->where('path', '.*');
