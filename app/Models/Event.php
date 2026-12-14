<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class Event extends Model {
    use HasFactory;

    protected $fillable = [
        "user_id","title","description","location","date",
        "time_start","time_end","category","status","capacity",
        "is_free","contact_email","image_url","registration_deadline",
    ];

    protected $casts = [
        "date" => "date",
        "registration_deadline" => "date",
        "is_free" => "boolean",
        "capacity" => "integer",
    ];

    public function organizer() {
        return $this->belongsTo(User::class, "user_id");
    }

    public function rsvps() {
        return $this->hasMany(EventRsvp::class);
    }

    public function attendees() {
        return $this->belongsToMany(User::class, "event_rsvps")
                    ->withPivot("status","rsvp_at")
                    ->withTimestamps();
    }

    public function getSeatsAvailableAttribute(): int {
        return max(0, $this->capacity - $this->rsvps()->count());
    }

    public function getIsFullAttribute(): bool {
        return $this->rsvps()->count() >= $this->capacity;
    }

    public function scopeUpcoming($query) {
        return $query->where("status","upcoming")
                     ->where("date",">=",now()->toDateString());
    }

    public function getRsvpCountAttribute(): int {
        return $this->rsvps()->count();
    }

    public function scopeByCategory($query, string $cat) {
        return $query->where("category", $cat);
    }

    public function scopeFree($query) {
        return $query->where("is_free", true);
    }
}