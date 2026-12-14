<?php

namespace Database\Seeders;

use Illuminate\Database\Seeder;
use App\Models\User;
use Illuminate\Support\Facades\Hash;

class UserSeeder extends Seeder
{
    public function run(): void {
        if (app()->isProduction()) {
            throw new \RuntimeException('Demo accounts are disabled in production.');
        }

        $demoPassword = env('DEMO_ACCOUNT_PASSWORD');

        if (! is_string($demoPassword) || $demoPassword === '') {
            throw new \RuntimeException('Set DEMO_ACCOUNT_PASSWORD in your local .env before seeding demo accounts.');
        }

        // Admin
        User::firstOrCreate(["email" => "admin@university.edu"], [
            "name" => "System Administrator",
            "password" => Hash::make($demoPassword),
            "role" => "admin",
        ]);

        // Faculty
        $faculty = [
            ["Prof. Maria Santos", "msantos@university.edu"],
            ["Prof. Jose Reyes", "jreyes@university.edu"],
            ["Prof. Ana Dizon", "adizon@university.edu"],
            ["Prof. Carlos Mendoza","cmendoza@university.edu"],
        ];

        foreach ($faculty as [$name, $email]) {
            User::firstOrCreate(["email" => $email], [
                "name" => $name,
                "password" => Hash::make($demoPassword),
                "role" => "faculty",
            ]);
        }

        // Students
        $students = [
            ["Juan dela Cruz", "student@university.edu", "2021-00123"],
            ["Maria Santos", "maria@university.edu", "2021-00456"],
            ["Pedro Reyes", "pedro@university.edu", "2021-00789"],
            ["Ana Gonzales", "ana@university.edu", "2021-01012"],
            ["Carlo Villanueva", "carlo@university.edu", "2022-00111"],
        ];

        foreach ($students as [$name, $email, $sid]) {
            User::firstOrCreate(["email" => $email], [
                "name" => $name,
                "password" => Hash::make($demoPassword),
                "role" => "student",
                "student_id" => $sid,
            ]);
        }

        $this->command->info("✅ Users seeded (1 admin, 4 faculty, 5 students).");
    }
}