<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\StudentRequest;
use App\Http\Resources\StudentResource;
use App\Models\Student;
use Illuminate\Http\Request;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Facades\Gate;

class StudentController extends Controller
{
    // GET STUDENTS

    public function index(Request $request): JsonResponse
    {
        Gate::authorize('viewAny', Student::class);

        $perPage = min(
            (int) $request->input('per_page', 10),
            50
        );

        $search = $request->input('search');

        $students = Student::query()
            ->when($search, fn ($q) =>
                $q->where(fn ($inner) =>
                    $inner
                        ->where('name', 'like', "%{$search}%")
                        ->orWhere('email', 'like', "%{$search}%")
                        ->orWhere('course', 'like', "%{$search}%")
                        ->orWhere('student_number', 'like', "%{$search}%")
                )
            )
            ->latest()
            ->paginate($perPage);

        return response()->json(
            StudentResource::collection($students)
                ->response()
                ->getData(true)
        );
    }

    // CREATE STUDENT

    public function store(StudentRequest $request): JsonResponse
    {
        Gate::authorize('create', Student::class);

        $student = Student::create(
            $request->validated()
        );

        return response()->json([
            'data' => new StudentResource($student)
        ], 201);
    }

    // VIEW STUDENT DETAILS

    public function show(Student $student): JsonResponse
    {
        Gate::authorize('view', $student);

        return response()->json(
            new StudentResource($student)
        );
    }

    // UPDATE STUDENT

    public function update(
        StudentRequest $request,
        Student $student
    ): JsonResponse
    {
        Gate::authorize('update', $student);

        $student->update(
            $request->validated()
        );

        return response()->json([
            'data' => new StudentResource($student)
        ]);
    }

    // DELETE STUDENT

    public function destroy(Student $student): JsonResponse
    {
        Gate::authorize('delete', $student);

        $student->delete();

        return response()->json(null, 204);
    }
}