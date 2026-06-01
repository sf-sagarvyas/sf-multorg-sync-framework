/**
 * RecordSyncEventTrigger
 * Subscribes to RecordSyncEvent__e on the TARGET org.
 * Author: Sagar Vyas | sf-sagarvyas
 */
trigger RecordSyncEventTrigger on RecordSyncEvent__e (after insert) {
    SyncEventConsumer.processEvents(Trigger.new);
}
