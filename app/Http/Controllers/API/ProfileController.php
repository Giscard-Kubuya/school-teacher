<?php

namespace App\Http\Controllers\API;

use App\Http\Controllers\Controller;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Validator;

class ProfileController extends Controller
{
    /**
     * Get teacher profile with teacher data
     */
    public function show($teacherId)
    {
        try {
            // Get teacher data
            $teacher = DB::table('teachers')
                ->where('id', $teacherId)
                ->first();

            if (!$teacher) {
                return response()->json([
                    'success' => false,
                    'error' => 'Teacher not found'
                ], 404);
            }

            // Get profile data
            $profile = DB::table('teacher_profiles')
                ->where('teacher_id', $teacherId)
                ->first();

            // Get education records
            $education = DB::table('teacher_education')
                ->where('teacher_id', $teacherId)
                ->get();

            // Get experience records
            $experience = DB::table('teacher_experience')
                ->where('teacher_id', $teacherId)
                ->get();

            return response()->json([
                'success' => true,
                'data' => [
                    'teacher' => $teacher,
                    'profile' => $profile,
                    'education' => $education,
                    'experience' => $experience,
                ],
                'timestamp' => now()->toIso8601String(),
            ]);
        } catch (\Exception $e) {
            return response()->json([
                'success' => false,
                'error' => 'Failed to fetch profile: ' . $e->getMessage()
            ], 500);
        }
    }

    /**
     * Create or update teacher profile (upsert)
     */
    public function upsert(Request $request, $teacherId)
    {
        try {
            // Validate teacher exists
            $teacher = DB::table('teachers')->where('id', $teacherId)->first();
            if (!$teacher) {
                return response()->json([
                    'success' => false,
                    'error' => 'Teacher not found'
                ], 404);
            }

            // Validate request data
            $validator = Validator::make($request->all(), [
                'title' => 'nullable|string',
                'first_name' => 'nullable|string',
                'last_name' => 'nullable|string',
                'middle_name' => 'nullable|string',
                'preferred_name' => 'nullable|string',
                'display_name' => 'nullable|string',
                'date_of_birth' => 'nullable|string',
                'nationality' => 'nullable|string',
                'languages_spoken' => 'nullable|string',
                'profile_image_url' => 'nullable|string',
                'personal_statement' => 'nullable|string',
                'research_interests' => 'nullable|string',
                'teaching_subjects' => 'nullable|string',
                'specializations' => 'nullable|string',
                'teaching_level' => 'nullable|string',
                'employment_status' => 'nullable|string',
                'employee_id' => 'nullable|string',
                'hire_date' => 'nullable|string',
                'office_location' => 'nullable|string',
                'office_hours' => 'nullable|string',
                'contact_data' => 'nullable|string',
                'home_address_data' => 'nullable|string',
                'work_address_data' => 'nullable|string',
                'education_data' => 'nullable|string',
                'experience_data' => 'nullable|string',
                'certifications' => 'nullable|string',
                'awards' => 'nullable|string',
                'publications' => 'nullable|string',
                'settings_data' => 'nullable|string',
                'preferences_data' => 'nullable|string',
                'is_public' => 'nullable|integer',
                'allow_student_contact' => 'nullable|integer',
                'show_contact_info' => 'nullable|integer',
                'show_personal_info' => 'nullable|integer',
                'profile_completion_score' => 'nullable|numeric',
                'education' => 'nullable|array',
                'experience' => 'nullable|array',
            ]);

            if ($validator->fails()) {
                return response()->json([
                    'success' => false,
                    'error' => 'Validation failed',
                    'errors' => $validator->errors()
                ], 422);
            }

            DB::beginTransaction();

            // Prepare profile data
            $profileData = $request->except(['education', 'experience']);
            $profileData['teacher_id'] = $teacherId;
            $profileData['last_profile_update'] = now()->toIso8601String();
            $profileData['updated_at'] = now();

            // Check if profile exists
            $existingProfile = DB::table('teacher_profiles')
                ->where('teacher_id', $teacherId)
                ->first();

            if ($existingProfile) {
                // Update existing profile
                DB::table('teacher_profiles')
                    ->where('teacher_id', $teacherId)
                    ->update($profileData);
            } else {
                // Insert new profile
                $profileData['created_at'] = now();
                DB::table('teacher_profiles')->insert($profileData);
            }

            // Handle education records
            if ($request->has('education')) {
                // Delete existing education records
                DB::table('teacher_education')
                    ->where('teacher_id', $teacherId)
                    ->delete();

                // Insert new education records
                foreach ($request->education as $edu) {
                    $eduData = [
                        'id' => $edu['id'] ?? \Illuminate\Support\Str::uuid(),
                        'teacher_id' => $teacherId,
                        'institution' => $edu['institution'] ?? '',
                        'degree' => $edu['degree'] ?? '',
                        'field_of_study' => $edu['fieldOfStudy'] ?? $edu['field_of_study'] ?? null,
                        'graduation_date' => $edu['graduationDate'] ?? $edu['graduation_date'] ?? null,
                        'gpa' => $edu['gpa'] ?? null,
                        'honors' => $edu['honors'] ?? null,
                        'thesis' => $edu['thesis'] ?? null,
                        'supervisor' => $edu['supervisor'] ?? null,
                        'description' => $edu['description'] ?? null,
                        'is_current' => $edu['isCurrent'] ?? $edu['is_current'] ?? 0,
                        'created_at' => now(),
                        'updated_at' => now(),
                    ];
                    DB::table('teacher_education')->insert($eduData);
                }
            }

            // Handle experience records
            if ($request->has('experience')) {
                // Delete existing experience records
                DB::table('teacher_experience')
                    ->where('teacher_id', $teacherId)
                    ->delete();

                // Insert new experience records
                foreach ($request->experience as $exp) {
                    $expData = [
                        'id' => $exp['id'] ?? \Illuminate\Support\Str::uuid(),
                        'teacher_id' => $teacherId,
                        'position' => $exp['position'] ?? '',
                        'institution' => $exp['institution'] ?? '',
                        'department' => $exp['department'] ?? null,
                        'location' => $exp['location'] ?? null,
                        'start_date' => $exp['startDate'] ?? $exp['start_date'] ?? '',
                        'end_date' => $exp['endDate'] ?? $exp['end_date'] ?? null,
                        'is_current' => $exp['isCurrent'] ?? $exp['is_current'] ?? 0,
                        'description' => $exp['description'] ?? null,
                        'achievements' => $exp['achievements'] ?? null,
                        'skills_used' => $exp['skillsUsed'] ?? $exp['skills_used'] ?? null,
                        'created_at' => now(),
                        'updated_at' => now(),
                    ];
                    DB::table('teacher_experience')->insert($expData);
                }
            }

            DB::commit();

            // Fetch updated profile
            $updatedProfile = DB::table('teacher_profiles')
                ->where('teacher_id', $teacherId)
                ->first();

            return response()->json([
                'success' => true,
                'data' => $updatedProfile,
                'message' => 'Profile saved successfully',
                'timestamp' => now()->toIso8601String(),
            ]);
        } catch (\Exception $e) {
            DB::rollBack();
            return response()->json([
                'success' => false,
                'error' => 'Failed to save profile: ' . $e->getMessage()
            ], 500);
        }
    }

    /**
     * Delete teacher profile
     */
    public function destroy($teacherId)
    {
        try {
            DB::beginTransaction();

            // Delete related records
            DB::table('teacher_education')->where('teacher_id', $teacherId)->delete();
            DB::table('teacher_experience')->where('teacher_id', $teacherId)->delete();
            DB::table('profile_images')->where('teacher_id', $teacherId)->delete();

            // Delete profile
            $deleted = DB::table('teacher_profiles')
                ->where('teacher_id', $teacherId)
                ->delete();

            if ($deleted === 0) {
                DB::rollBack();
                return response()->json([
                    'success' => false,
                    'error' => 'Profile not found'
                ], 404);
            }

            DB::commit();

            return response()->json([
                'success' => true,
                'message' => 'Profile deleted successfully',
                'timestamp' => now()->toIso8601String(),
            ]);
        } catch (\Exception $e) {
            DB::rollBack();
            return response()->json([
                'success' => false,
                'error' => 'Failed to delete profile: ' . $e->getMessage()
            ], 500);
        }
    }
}