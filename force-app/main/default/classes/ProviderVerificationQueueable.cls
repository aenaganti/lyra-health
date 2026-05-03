/**
 * Async NPI verification engine. Processes records in slices of BATCH_SIZE to stay
 * well within the 120-second total-callout-time limit and self-chains for the remainder.
 *
 * Async limit rationale:
 *   - Max callouts per transaction: 100
 *   - Max total callout time: 120 s
 *   - At a conservative 3-5 s per API round-trip, 20 callouts ≈ 60-100 s — safe headroom.
 *   - Increase BATCH_SIZE only after measuring p99 latency from the credentialing provider.
 *
 * Heap / DML discipline:
 *   - Only record IDs are serialised into the Queueable (not full SObjects).
 *   - Records are re-queried once per batch via the Selector before the callout loop.
 *   - All DML goes through a single fflib UnitOfWork.commitWork() call.
 *   - Low-risk provisioning and status updates share one UoW; Platform Event publish
 *     happens after commitWork so a DML rollback does not suppress the event.
 */
public class ProviderVerificationQueueable implements Queueable, Database.AllowsCallouts {
    @TestVisible
    private static final Integer BATCH_SIZE = 20;
    /**
     * When set from an @IsTest method, overrides {@link #BATCH_SIZE} for that transaction only
     * (reset in a finally block in tests). Production always uses BATCH_SIZE.
     */
    @TestVisible
    private static Integer batchSizeForTest;
    private static final String CLASS_NAME = 'ProviderVerificationQueueable';

    private final List<Id> recordIds;
    private final Integer startIndex;

    public ProviderVerificationQueueable(List<Id> recordIds, Integer startIndex) {
        this.recordIds = recordIds;
        this.startIndex = startIndex;
    }

    public void execute(QueueableContext ctx) {
        Integer effectiveBatch =
            (System.Test.isRunningTest() && batchSizeForTest != null) ? batchSizeForTest : BATCH_SIZE;
        Integer endIndex = Math.min(startIndex + effectiveBatch, recordIds.size());

        Set<Id> batchIdSet = new Set<Id>();
        for (Integer i = startIndex; i < endIndex; i++) {
            batchIdSet.add(recordIds[i]);
        }

        // Single SOQL before any callout loop — no queries inside the loop below
        List<Provider_Application__c> applications = new ProviderApplicationSelector()
            .selectByIds(batchIdSet);

        ICredentialingService credService = (ICredentialingService) Application.Service.newInstance(
            ICredentialingService.class
        );
        IExceptionLogger logger = Application.newExceptionLogger();

        List<Provider_Application__c> lowRiskApps = new List<Provider_Application__c>();
        List<Provider_Application__c> highRiskApps = new List<Provider_Application__c>();
        List<Provider_Application__c> appsToUpdate = new List<Provider_Application__c>();

        for (Provider_Application__c app : applications) {
            try {
                CredentialingResult result = credService.verify(app.NPI_Number__c);

                // Stage field values — no DML yet, collect all results first
                app.Status__c = 'Verified';
                app.Risk_Tier__c = result.riskTier;
                app.Verification_ID__c = result.verificationId;
                appsToUpdate.add(app);

                if (result.riskTier == 'Low') {
                    lowRiskApps.add(app);
                } else {
                    highRiskApps.add(app);
                }
            } catch (Exception ex) {
                logger.logException(
                    String.valueOf(app.Id),
                    ex,
                    'ERROR',
                    CLASS_NAME,
                    'execute',
                    UserInfo.getUserId()
                );
            }
        }

        // One UoW covers all status updates + low-risk Contact/Account creation.
        // Parent SObjectTypes (Account) must appear before child types (Contact) in the list.
        if (!appsToUpdate.isEmpty()) {
            fflib_ISObjectUnitOfWork uow = Application.UnitOfWork.newInstance();
            for (Provider_Application__c app : appsToUpdate) {
                uow.registerDirty(app);
            }
            if (!lowRiskApps.isEmpty()) {
                ProviderApplicationService.registerLowRiskProvision(lowRiskApps, uow);
            }
            try {
                uow.commitWork();
            } catch (Exception ex) {
                logger.logException(
                    null,
                    ex,
                    'ERROR',
                    CLASS_NAME,
                    'execute',
                    UserInfo.getUserId()
                );
            }
        }

        // Publish after commitWork — Platform Event delivery is not rolled back with DML,
        // but publishing before commit would fire even if the status update fails.
        if (!highRiskApps.isEmpty()) {
            ComplianceTaskService.publishVerificationEvents(highRiskApps, logger);
        }

        // Self-chain only when there are remaining records and we have quota left
        if (endIndex < recordIds.size() && Limits.getQueueableJobs() < Limits.getLimitQueueableJobs()) {
            System.enqueueJob(new ProviderVerificationQueueable(recordIds, endIndex));
        }
    }
}