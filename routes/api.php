<?php

use Illuminate\Support\Facades\Route;

use App\Http\Controllers\Api\StudentController;
use App\Http\Controllers\Api\V1\AuthController;
use App\Http\Controllers\Api\V1\AnnouncementController;
use App\Http\Controllers\Api\V1\EventController;
use App\Http\Controllers\Api\V1\ScheduleController;
use App\Http\Controllers\Api\V1\NotificationController;
use App\Http\Controllers\Api\V1\ChatbotController;
use App\Http\Controllers\Api\V1\UserController;

use App\Http\Middleware\EnsureIsAdmin;
use App\Http\Middleware\EnsureIsFaculty;

// Health Check

Route::get('/v1/health', function () {
    return response()->json([
        'success' => true,
        'message' => 'CampusConnect API is running.',
        'version' => '1.0.0',
        'timestamp' => now()->toDateTimeString(),
    ], 200);
});

// Public authentication routes

Route::prefix("v1/auth")->group(function () {

    Route::post("/register", [AuthController::class, "register"]);
    Route::post("/login", [AuthController::class, "login"]);

});

// Protected authentication routes

Route::prefix("v1/auth")->middleware("auth:sanctum")->group(function () {

    Route::post("/logout", [AuthController::class, "logout"]);
    Route::post("/logout-all", [AuthController::class, "logoutAll"]);
    Route::get("/me", [AuthController::class, "me"]);
    Route::put("/profile", [AuthController::class, "updateProfile"]);

});

// Protected API routes

Route::prefix("v1")->middleware("auth:sanctum")->group(function () {

    // All authenticated users

    // Announcements

    Route::get("/announcements", [AnnouncementController::class, "index"]);
    Route::get("/announcements/{id}", [AnnouncementController::class, "show"]);

    // Events

    Route::get("/events", [EventController::class, "index"]);
    Route::get("/events/{id}", [EventController::class, "show"]);
    Route::post("/events/{id}/rsvp", [EventController::class, "rsvp"]);

    // Schedules

    Route::get("/schedules", [ScheduleController::class, "index"]);

    // Notifications

    Route::get("/notifications", [NotificationController::class, "index"]);
    Route::get("/notifications/{id}", [NotificationController::class, "show"]);
    Route::patch("/notifications/{id}/read", [NotificationController::class, "markAsRead"]);
    Route::delete("/notifications/{id}", [NotificationController::class, "destroy"]);

    // Chatbot

    Route::post("/chatbot", [ChatbotController::class, "chat"]);
    Route::get("/chatbot/history", [ChatbotController::class, "history"]);

    // Staff may manage their own announcements; administrators may manage all.

    Route::middleware(EnsureIsFaculty::class)->group(function () {

        Route::post("/announcements", [AnnouncementController::class, "store"]);
        Route::put("/announcements/{id}", [AnnouncementController::class, "update"]);
        Route::delete("/announcements/{id}", [AnnouncementController::class, "destroy"]);

    });

    // Staff may manage their own events; administrators may manage all.

    Route::middleware(EnsureIsFaculty::class)->group(function () {

        Route::post("/events", [EventController::class, "store"]);
        Route::put("/events/{id}", [EventController::class, "update"]);
        Route::delete("/events/{id}", [EventController::class, "destroy"]);

    });

    Route::middleware(EnsureIsAdmin::class)->group(function () {
        Route::apiResource('users', UserController::class);
        Route::post('/notifications', [NotificationController::class, 'store']);
        Route::put('/notifications/{id}', [NotificationController::class, 'update']);
        Route::post('/schedules', [ScheduleController::class, 'store']);
        Route::put('/schedules/{id}', [ScheduleController::class, 'update']);
        Route::delete('/schedules/{id}', [ScheduleController::class, 'destroy']);
    });

});

// =============================================
// MODULE 15 - STUDENT CRUD
// =============================================

Route::prefix('v1')->middleware(['auth:sanctum', EnsureIsAdmin::class])->group(function () {

    Route::apiResource('students', StudentController::class);

});