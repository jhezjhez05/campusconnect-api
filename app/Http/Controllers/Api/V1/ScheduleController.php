<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Traits\ApiResponseTrait;
use App\Models\Schedule;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class ScheduleController extends Controller {
    use ApiResponseTrait;

    public function index(Request $request): JsonResponse {
        $user = $request->user();

        $query = Schedule::query();

        if (!$user->isAdmin()) {
            $query->where('user_id', $user->id)->currentSemester();
        } elseif ($request->filled('user_id')) {
            $query->where('user_id', $request->integer('user_id'));
        }

        if ($request->filled('semester')) $query->where('semester', $request->query('semester'));
        if ($request->filled('school_year')) $query->where('school_year', $request->query('school_year'));

        if ($request->has('day'))
            $query->forDay(
                ucfirst(strtolower($request->query('day')))
            );

        $schedules = $query
            ->orderByRaw("CASE day WHEN 'Monday' THEN 1 WHEN 'Tuesday' THEN 2 WHEN 'Wednesday' THEN 3 WHEN 'Thursday' THEN 4 WHEN 'Friday' THEN 5 WHEN 'Saturday' THEN 6 ELSE 7 END")
            ->orderBy('time_start')
            ->get();

        $grouped = $schedules->groupBy('day');

        $days = [
            'Monday','Tuesday','Wednesday','Thursday',
            'Friday','Saturday','Sunday'
        ];

        $weekly = collect($days)->map(fn($d) => [
            'day' => $d,
            'classes' => $grouped->get($d,collect())->values()
        ]);

        $unique = $schedules->unique('subject_code');

        return $this->successResponse([
            'student' => [
                'id' => $user->id,
                'name' => $user->name,
                'student_id' => $user->student_id
            ],
            'weekly_schedule' => $weekly,
            'summary' => [
                'total_subjects' => $unique->count(),
                'total_units' => $unique->sum('units'),
                'school_year' => '2025-2026',
                'semester' => '1st'
            ],
        ],'Schedule retrieved.');
    }

    public function store(Request $request): JsonResponse {
        $validated = $request->validate([
            'user_id' => ['required', 'exists:users,id'],
            'subject_code' => ['required', 'string', 'max:20'],
            'subject_name' => ['required', 'string', 'max:255'],
            'instructor' => ['required', 'string', 'max:255'],
            'room' => ['required', 'string', 'max:255'],
            'day' => ['required', 'in:Monday,Tuesday,Wednesday,Thursday,Friday,Saturday,Sunday'],
            'time_start' => ['required', 'date_format:H:i:s'],
            'time_end' => ['required', 'date_format:H:i:s', 'after:time_start'],
            'units' => ['sometimes', 'integer', 'min:1', 'max:255'],
            'section' => ['nullable', 'string', 'max:20'],
            'type' => ['required', 'in:Lecture,Laboratory,Lecture/Laboratory'],
            'semester' => ['required', 'string', 'max:20'],
            'school_year' => ['required', 'string', 'max:20'],
        ]);

        return $this->createdResponse(Schedule::create($validated), 'Schedule created.');
    }

    public function update(Request $request, string $id): JsonResponse {
        $schedule = Schedule::find($id);

        if (!$schedule) return $this->notFoundResponse('Schedule');

        $validated = $request->validate([
            'user_id' => ['sometimes', 'required', 'exists:users,id'],
            'subject_code' => ['sometimes', 'required', 'string', 'max:20'],
            'subject_name' => ['sometimes', 'required', 'string', 'max:255'],
            'instructor' => ['sometimes', 'required', 'string', 'max:255'],
            'room' => ['sometimes', 'required', 'string', 'max:255'],
            'day' => ['sometimes', 'required', 'in:Monday,Tuesday,Wednesday,Thursday,Friday,Saturday,Sunday'],
            'time_start' => ['sometimes', 'required', 'date_format:H:i:s'],
            'time_end' => ['sometimes', 'required', 'date_format:H:i:s'],
            'units' => ['sometimes', 'integer', 'min:1', 'max:255'],
            'section' => ['sometimes', 'nullable', 'string', 'max:20'],
            'type' => ['sometimes', 'required', 'in:Lecture,Laboratory,Lecture/Laboratory'],
            'semester' => ['sometimes', 'required', 'string', 'max:20'],
            'school_year' => ['sometimes', 'required', 'string', 'max:20'],
        ]);

        $schedule->update($validated);

        return $this->successResponse($schedule->fresh(), 'Schedule updated.');
    }

    public function destroy(string $id): JsonResponse {
        $schedule = Schedule::find($id);

        if (!$schedule) return $this->notFoundResponse('Schedule');

        $schedule->delete();

        return $this->successResponse(null, 'Schedule deleted.');
    }
}