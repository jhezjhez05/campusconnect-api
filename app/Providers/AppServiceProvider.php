<?php

namespace App\Providers;

use App\Models\Announcement;
use App\Models\Event;
use App\Models\Student;
use App\Policies\AnnouncementPolicy;
use App\Policies\EventPolicy;
use App\Policies\StudentPolicy;
use Illuminate\Support\Facades\Gate;
use Illuminate\Support\ServiceProvider;

class AppServiceProvider extends ServiceProvider
{
    /**
     * Register any application services.
     */
    public function register(): void
    {
        //
    }

    /**
     * Bootstrap any application services.
     */
    public function boot(): void
    {
        Gate::policy(Announcement::class, AnnouncementPolicy::class);
        Gate::policy(Event::class, EventPolicy::class);
        Gate::policy(Student::class, StudentPolicy::class);
    }
}
