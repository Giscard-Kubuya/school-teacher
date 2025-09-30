<?php

use Illuminate\Support\Facades\Broadcast;

Broadcast::channel('App.Models.User.{id}', function ($user, $id) {
    return (int) $user->id === (int) $id;
});

// Public channel for sync data changes - available to all connected clients
Broadcast::channel('sync-data-changed', function () {
    return true;
});
