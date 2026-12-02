<?php

namespace Tests\Feature;

use App\Livewire\Features\Activity\Timeline;
use App\Models\Activity;
use App\Models\Song;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Livewire\Livewire;
use Tests\TestCase;

class TimelinePrivacyTest extends TestCase
{
    use RefreshDatabase;

    public function test_following_timeline_hides_private_followed_users_but_keeps_own_activity(): void
    {
        $viewer = User::factory()->create(['is_private' => true]);
        $followed = User::factory()->create();
        $viewer->following()->attach($followed);

        $song = Song::create([
            'id' => 1,
            'title' => 'Test song',
            'artist_id' => 1,
            'artist_name' => 'Test artist',
            'image_url' => '',
            'audio_url' => '',
        ]);

        $ownActivity = $this->createActivity($viewer, $song);
        $followedActivity = $this->createActivity($followed, $song);

        $timeline = Livewire::actingAs($viewer)->test(Timeline::class)
            ->assertViewHas('activities', fn ($activities) => $activities->pluck('id')->values()->all() === [
                $followedActivity->id, $ownActivity->id,
            ]);

        $followed->update(['is_private' => true]);

        $timeline->call('$refresh')
            ->assertViewHas('activities', fn ($activities) => $activities->pluck('id')->values()->all() === [$ownActivity->id]);

        Livewire::test(Timeline::class)
            ->assertSet('activityIds', [$ownActivity->id]);
    }

    private function createActivity(User $user, Song $song): Activity
    {
        return Activity::create([
            'user_id' => $user->id,
            'song_id' => $song->id,
            'old_state' => 0,
            'new_state' => 1,
        ]);
    }
}
