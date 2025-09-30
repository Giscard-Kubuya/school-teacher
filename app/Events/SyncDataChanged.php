<?php

namespace App\Events;

use Illuminate\Broadcasting\Channel;
use Illuminate\Broadcasting\InteractsWithSockets;
use Illuminate\Broadcasting\PresenceChannel;
use Illuminate\Broadcasting\PrivateChannel;
use Illuminate\Contracts\Broadcasting\ShouldBroadcast;
use Illuminate\Foundation\Events\Dispatchable;
use Illuminate\Queue\SerializesModels;

class SyncDataChanged implements ShouldBroadcast
{
    use Dispatchable, InteractsWithSockets, SerializesModels;

    public $tableName;
    public $changeType;
    public $recordId;
    public $timestamp;

    /**
     * Create a new event instance.
     */
    public function __construct($tableName, $changeType, $recordId = null)
    {
        $this->tableName = $tableName;
        $this->changeType = $changeType; // 'insert', 'update', 'delete'
        $this->recordId = $recordId;
        $this->timestamp = now()->toISOString();
    }

    /**
     * Get the channels the event should broadcast on.
     *
     * @return array<int, \Illuminate\Broadcasting\Channel>
     */
    public function broadcastOn(): array
    {
        return [
            new Channel('sync-data-changed'),
        ];
    }

    /**
     * The event's broadcast name.
     */
    public function broadcastAs(): string
    {
        return 'data.changed';
    }

    /**
     * Get the data to broadcast.
     */
    public function broadcastWith(): array
    {
        return [
            'table_name' => $this->tableName,
            'change_type' => $this->changeType,
            'record_id' => $this->recordId,
            'timestamp' => $this->timestamp,
        ];
    }
}
