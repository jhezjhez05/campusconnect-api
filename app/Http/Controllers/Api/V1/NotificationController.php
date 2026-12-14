<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Traits\ApiResponseTrait;
use App\Models\Notification;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class NotificationController extends Controller {
    use ApiResponseTrait;

    public function index(Request $request): JsonResponse {
        $user = $request->user();

        $query = Notification::query();

        if (!$user->isAdmin()) {
            $query->where('user_id', $user->id);
        } elseif ($request->filled('user_id')) {
            $query->where('user_id', $request->integer('user_id'));
        }

        if ($request->boolean('unread'))
            $query->unread();

        if ($request->has('type'))
            $query->byType($request->query('type'));

        $notifications = $query->orderBy('is_read')
                               ->orderByDesc('created_at')
                               ->get();

        $unreadQuery = Notification::query()->unread();
        if (!$user->isAdmin()) $unreadQuery->where('user_id', $user->id);
        elseif ($request->filled('user_id')) $unreadQuery->where('user_id', $request->integer('user_id'));
        $unreadCount = $unreadQuery->count();

        return $this->successResponse([
            'unread_count' => $unreadCount,
            'notifications' => $notifications
        ],'Notifications retrieved.');
    }

    public function show(Request $request, string $id): JsonResponse {
        $n = $this->findForUser($request, $id);

        if (!$n)
            return $this->notFoundResponse('Notification');

        return $this->successResponse($n,'Notification retrieved.');
    }

    public function markAsRead(Request $request, string $id): JsonResponse {
        $n = $this->findForUser($request, $id);

        if (!$n)
            return $this->notFoundResponse('Notification');

        $n->markAsRead();

        return $this->successResponse(
            $n->fresh(),
            'Notification marked as read.'
        );
    }

    public function destroy(Request $request, string $id): JsonResponse {
        $n = $this->findForUser($request, $id);

        if (!$n)
            return $this->notFoundResponse('Notification');

        $n->delete();

        return $this->successResponse(null,'Notification deleted.');
    }

    public function store(Request $request): JsonResponse {
        $validated = $request->validate([
            'user_id' => ['required', 'exists:users,id'],
            'title' => ['required', 'string', 'max:255'],
            'message' => ['required', 'string'],
            'type' => ['sometimes', 'in:info,warning,success,alert'],
            'icon' => ['nullable', 'string', 'max:50'],
            'action_url' => ['nullable', 'string', 'max:255'],
        ]);

        return $this->createdResponse(Notification::create($validated), 'Notification created.');
    }

    public function update(Request $request, string $id): JsonResponse {
        $notification = Notification::find($id);
        if (!$notification) return $this->notFoundResponse('Notification');

        $validated = $request->validate([
            'user_id' => ['sometimes', 'required', 'exists:users,id'],
            'title' => ['sometimes', 'required', 'string', 'max:255'],
            'message' => ['sometimes', 'required', 'string'],
            'type' => ['sometimes', 'in:info,warning,success,alert'],
            'icon' => ['sometimes', 'nullable', 'string', 'max:50'],
            'is_read' => ['sometimes', 'boolean'],
            'action_url' => ['sometimes', 'nullable', 'string', 'max:255'],
        ]);
        $notification->update($validated);

        return $this->successResponse($notification->fresh(), 'Notification updated.');
    }

    private function findForUser(Request $request, string $id): ?Notification {
        $query = Notification::query();
        if (!$request->user()->isAdmin()) $query->where('user_id', $request->user()->id);
        return $query->find($id);
    }
}