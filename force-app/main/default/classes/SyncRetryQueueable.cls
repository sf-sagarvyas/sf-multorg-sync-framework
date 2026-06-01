/**
 * SyncRetryQueueable
 * Handles retry logic for failed sync events using exponential backoff.
 * Author: Sagar Vyas | sf-sagarvyas
 */
public class SyncRetryQueueable implements Queueable {
    private RecordSyncEvent__e failedEvent;

    public SyncRetryQueueable(RecordSyncEvent__e evt) {
        this.failedEvent = evt;
    }

    public void execute(QueueableContext ctx) {
        RecordSyncEvent__e retryEvt = failedEvent.clone();
        retryEvt.RetryCount__c = (failedEvent.RetryCount__c != null ? failedEvent.RetryCount__c : 0) + 1;
        SyncEventConsumer.processEvents(new List<RecordSyncEvent__e>{ retryEvt });
    }
}
