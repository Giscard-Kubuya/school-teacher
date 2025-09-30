<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\SchoolApp\Schedule;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Validator;
use Illuminate\Support\Str;

class ScheduleController extends Controller
{
    /**
     * Display a listing of schedules
     */
    public function index(Request $request)
    {
        $query = Schedule::query();

        // Filter by teacher
        if ($request->has('teacher_id')) {
            $query->where('teacher_id', $request->teacher_id);
        }

        // Filter by course
        if ($request->has('course_id')) {
            $query->where('course_id', $request->course_id);
        }

        // Filter by type
        if ($request->has('type')) {
            $query->where('type', $request->type);
        }

        // Filter by status
        if ($request->has('status')) {
            $query->where('status', $request->status);
        }

        // Filter by sync status (for sync operations)
        if ($request->has('sync_status')) {
            $query->where('sync_status', $request->sync_status);
        }

        // Filter by is_dirty (for sync operations)
        if ($request->has('is_dirty')) {
            $query->where('is_dirty', $request->boolean('is_dirty'));
        }

        // Search functionality
        if ($request->has('search')) {
            $search = $request->search;
            $query->where(function ($q) use ($search) {
                $q->where('title', 'like', "%{$search}%")
                  ->orWhere('description', 'like', "%{$search}%")
                  ->orWhere('location', 'like', "%{$search}%");
            });
        }

        $schedules = $query->orderBy('start_time', 'asc')->get();

        return response()->json([
            'success' => true,
            'data' => $schedules->map->toFlutterFormat(),
            'message' => 'Schedules retrieved successfully'
        ]);
    }

    /**
     * Get schedules for a specific teacher
     */
    public function getByTeacher($teacherId, Request $request)
    {
        $query = Schedule::where('teacher_id', $teacherId);

        // Additional filters for sync optimization
        if ($request->has('sync_status')) {
            $query->where('sync_status', $request->sync_status);
        }

        if ($request->has('is_dirty')) {
            $query->where('is_dirty', $request->boolean('is_dirty'));
        }

        $schedules = $query->orderBy('start_time', 'asc')->get();

        return response()->json([
            'success' => true,
            'data' => $schedules->map->toFlutterFormat(),
            'message' => "Schedules for teacher {$teacherId} retrieved successfully"
        ]);
    }

    /**
     * Store a newly created schedule
     */
    public function store(Request $request)
    {
        $validator = Validator::make($request->all(), [
            'teacher_id' => 'required|uuid|exists:teachers,id',
            'title' => 'required|string|max:255',
            'type' => 'required|string',
            'start_time' => 'required|date',
            'end_time' => 'required|date|after:start_time',
            'course_id' => 'nullable|uuid|exists:courses,id',
            'description' => 'nullable|string',
            'location' => 'nullable|string',
            'status' => 'nullable|string|in:scheduled,inProgress,completed,cancelled,postponed',
            'priority' => 'nullable|string|in:low,medium,high,urgent',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'success' => false,
                'message' => 'Validation failed',
                'errors' => $validator->errors()
            ], 422);
        }

        $data = $request->all();

        // Generate UUID if not provided
        if (!isset($data['id'])) {
            $data['id'] = (string) Str::uuid();
        }

        // Convert arrays to comma-separated strings for database storage
        if (isset($data['participant_ids']) && is_array($data['participant_ids'])) {
            $data['participant_ids'] = implode(',', $data['participant_ids']);
        }
        if (isset($data['attachments']) && is_array($data['attachments'])) {
            $data['attachments'] = implode(',', $data['attachments']);
        }

        // Set sync metadata
        $data['sync_status'] = 'synced';
        $data['is_dirty'] = false;
        $data['last_sync_at'] = now();

        $schedule = Schedule::create($data);

        return response()->json([
            'success' => true,
            'data' => $schedule->toFlutterFormat(),
            'message' => 'Schedule created successfully'
        ], 201);
    }

    /**
     * Display the specified schedule
     */
    public function show($id)
    {
        $schedule = Schedule::find($id);

        if (!$schedule) {
            return response()->json([
                'success' => false,
                'message' => 'Schedule not found'
            ], 404);
        }

        return response()->json([
            'success' => true,
            'data' => $schedule->toFlutterFormat(),
            'message' => 'Schedule retrieved successfully'
        ]);
    }

    /**
     * Update the specified schedule
     */
    public function update(Request $request, $id)
    {
        $schedule = Schedule::find($id);

        if (!$schedule) {
            return response()->json([
                'success' => false,
                'message' => 'Schedule not found'
            ], 404);
        }

        $validator = Validator::make($request->all(), [
            'teacher_id' => 'sometimes|required|uuid|exists:teachers,id',
            'title' => 'sometimes|required|string|max:255',
            'type' => 'sometimes|required|string',
            'start_time' => 'sometimes|required|date',
            'end_time' => 'sometimes|required|date',
            'course_id' => 'nullable|uuid|exists:courses,id',
            'description' => 'nullable|string',
            'location' => 'nullable|string',
            'status' => 'nullable|string|in:scheduled,inProgress,completed,cancelled,postponed',
            'priority' => 'nullable|string|in:low,medium,high,urgent',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'success' => false,
                'message' => 'Validation failed',
                'errors' => $validator->errors()
            ], 422);
        }

        $data = $request->all();

        // Convert arrays to comma-separated strings for database storage
        if (isset($data['participant_ids']) && is_array($data['participant_ids'])) {
            $data['participant_ids'] = implode(',', $data['participant_ids']);
        }
        if (isset($data['attachments']) && is_array($data['attachments'])) {
            $data['attachments'] = implode(',', $data['attachments']);
        }

        // Update sync metadata
        $data['sync_status'] = 'synced';
        $data['is_dirty'] = false;
        $data['last_sync_at'] = now();

        $schedule->update($data);

        return response()->json([
            'success' => true,
            'data' => $schedule->fresh()->toFlutterFormat(),
            'message' => 'Schedule updated successfully'
        ]);
    }

    /**
     * Remove the specified schedule (soft delete)
     */
    public function destroy($id)
    {
        $schedule = Schedule::find($id);

        if (!$schedule) {
            return response()->json([
                'success' => false,
                'message' => 'Schedule not found'
            ], 404);
        }

        $schedule->delete();

        return response()->json([
            'success' => true,
            'message' => 'Schedule deleted successfully'
        ]);
    }

    /**
     * Get sync status for schedules
     */
    public function getSyncStatus(Request $request)
    {
        $query = Schedule::query();

        if ($request->has('teacher_id')) {
            $query->where('teacher_id', $request->teacher_id);
        }

        $stats = [
            'total' => $query->count(),
            'pending' => $query->where('sync_status', 'pending')->count(),
            'synced' => $query->where('sync_status', 'synced')->count(),
            'errors' => $query->where('sync_status', 'error')->count(),
            'conflicts' => $query->where('sync_status', 'conflict')->count(),
        ];

        $schedules = $query->select(['id', 'title', 'type', 'status', 'sync_status', 'is_dirty', 'sync_version', 'last_sync_at', 'updated_at'])
                           ->orderBy('updated_at', 'desc')
                           ->get();

        return response()->json([
            'success' => true,
            'data' => $schedules,
            'stats' => $stats,
            'timestamp' => now()->toISOString(),
            'message' => 'Sync status retrieved successfully'
        ]);
    }

    /**
     * Force sync all schedules for a teacher
     */
    public function forceSyncTeacher($teacherId)
    {
        $schedules = Schedule::where('teacher_id', $teacherId)->get();

        $updated = 0;
        foreach ($schedules as $schedule) {
            $schedule->update([
                'sync_status' => 'pending',
                'is_dirty' => true,
                'last_sync_at' => now(),
            ]);
            $updated++;
        }

        return response()->json([
            'success' => true,
            'schedules_updated' => $updated,
            'message' => "Force sync initiated for {$updated} schedules"
        ]);
    }

    /**
     * Get sync conflicts
     */
    public function getSyncConflicts()
    {
        $conflicts = Schedule::where('sync_status', 'conflict')
                            ->orderBy('updated_at', 'desc')
                            ->get();

        return response()->json([
            'success' => true,
            'data' => $conflicts->map(function ($schedule) {
                return [
                    'id' => $schedule->id,
                    'title' => $schedule->title,
                    'type' => $schedule->type,
                    'conflict_data' => json_decode($schedule->conflict_data, true),
                    'updated_at' => $schedule->updated_at->toISOString(),
                ];
            }),
            'message' => 'Sync conflicts retrieved successfully'
        ]);
    }

    /**
     * Resolve a specific conflict
     */
    public function resolveConflict(Request $request, $id)
    {
        $schedule = Schedule::find($id);

        if (!$schedule) {
            return response()->json([
                'success' => false,
                'message' => 'Schedule not found'
            ], 404);
        }

        $validator = Validator::make($request->all(), [
            'resolution' => 'required|string|in:serverWins,clientWins,manualMerge,skipSync',
            'merged_data' => 'required_if:resolution,manualMerge|array'
        ]);

        if ($validator->fails()) {
            return response()->json([
                'success' => false,
                'message' => 'Validation failed',
                'errors' => $validator->errors()
            ], 422);
        }

        $resolution = $request->resolution;

        switch ($resolution) {
            case 'serverWins':
                // Keep current server data, mark as synced
                $schedule->update([
                    'sync_status' => 'synced',
                    'is_dirty' => false,
                    'conflict_data' => null,
                    'last_sync_at' => now(),
                ]);
                break;

            case 'clientWins':
                // Mark as pending to push client data
                $schedule->update([
                    'sync_status' => 'pending',
                    'is_dirty' => true,
                    'conflict_data' => null,
                    'last_sync_at' => now(),
                ]);
                break;

            case 'manualMerge':
                // Apply merged data
                $mergedData = $request->merged_data;
                $mergedData['sync_status'] = 'synced';
                $mergedData['is_dirty'] = false;
                $mergedData['conflict_data'] = null;
                $mergedData['last_sync_at'] = now();

                $schedule->update($mergedData);
                break;

            case 'skipSync':
                // Mark as synced but keep original data
                $schedule->update([
                    'sync_status' => 'synced',
                    'is_dirty' => false,
                    'conflict_data' => null,
                    'last_sync_at' => now(),
                ]);
                break;
        }

        return response()->json([
            'success' => true,
            'message' => "Conflict resolved using {$resolution} strategy"
        ]);
    }

    /**
     * Bulk sync operations
     */
    public function bulkSync(Request $request)
    {
        $validator = Validator::make($request->all(), [
            'schedule_ids' => 'required|array',
            'schedule_ids.*' => 'uuid|exists:schedules,id',
            'operation' => 'required|string|in:mark_dirty,mark_synced,force_sync'
        ]);

        if ($validator->fails()) {
            return response()->json([
                'success' => false,
                'message' => 'Validation failed',
                'errors' => $validator->errors()
            ], 422);
        }

        $scheduleIds = $request->schedule_ids;
        $operation = $request->operation;
        $updated = 0;

        foreach ($scheduleIds as $scheduleId) {
            $schedule = Schedule::find($scheduleId);
            if (!$schedule) continue;

            switch ($operation) {
                case 'mark_dirty':
                    $schedule->update([
                        'sync_status' => 'pending',
                        'is_dirty' => true,
                        'last_sync_at' => now(),
                    ]);
                    break;

                case 'mark_synced':
                    $schedule->update([
                        'sync_status' => 'synced',
                        'is_dirty' => false,
                        'last_sync_at' => now(),
                    ]);
                    break;

                case 'force_sync':
                    $schedule->update([
                        'sync_status' => 'pending',
                        'is_dirty' => true,
                        'sync_version' => $schedule->sync_version + 1,
                        'last_sync_at' => now(),
                    ]);
                    break;
            }
            $updated++;
        }

        return response()->json([
            'success' => true,
            'updated_count' => $updated,
            'operation' => $operation,
            'message' => "Bulk {$operation} completed for {$updated} schedules"
        ]);
    }
}