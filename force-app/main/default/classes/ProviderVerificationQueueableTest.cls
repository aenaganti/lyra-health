@IsTest(IsParallel = false)
private class ProviderVerificationQueueableTest {
    @IsTest
    static void execute_lowRisk_updatesStatusAndProvisionsAccount() {
        clearServiceMocks();
        Provider_Application__c app = newProviderApplication('4444444444');

        Test.startTest();
        insert app;
        Test.stopTest();

        Provider_Application__c updated = [
            SELECT Status__c, Risk_Tier__c, Verification_ID__c, Account__c
            FROM Provider_Application__c
            WHERE Id = :app.Id
        ];
        System.assertEquals('Verified', updated.Status__c);
        System.assertEquals('Low', updated.Risk_Tier__c);
        System.assert(updated.Verification_ID__c.startsWith('MOCK-VER-'));
        System.assertNotEquals(null, updated.Account__c);
        System.assertEquals(
            1,
            [SELECT COUNT() FROM Contact WHERE AccountId = :updated.Account__c]
        );
    }

    @IsTest
    static void execute_highRisk_publishesVerificationEventAndCreatesTasks() {
        clearServiceMocks();
        Provider_Application__c app = newProviderApplication('5555555555');

        Test.startTest();
        insert app;
        Test.stopTest();

        Provider_Application__c updated = [
            SELECT Status__c, Risk_Tier__c
            FROM Provider_Application__c
            WHERE Id = :app.Id
        ];
        System.assertEquals('Verified', updated.Status__c);
        System.assertEquals('High', updated.Risk_Tier__c);
        System.assertEquals(
            5,
            [SELECT COUNT() FROM Compliance_Task__c WHERE Provider_Application__c = :app.Id]
        );
    }

    @IsTest
    static void execute_verifyFailure_logsExceptionPerRecord() {
        clearServiceMocks();
        Application.Service.setMock(ICredentialingService.class, new ThrowingCredentialingService());
        CountingExceptionLogger logger = new CountingExceptionLogger();
        Application.Service.setMock(IExceptionLogger.class, logger);

        Provider_Application__c app = newProviderApplication('6666666666');

        Test.startTest();
        insert app;
        Test.stopTest();

        System.assertEquals(1, logger.getExceptionLogCount(), 'One failed verify should log once');
        Provider_Application__c unchanged = [
            SELECT Status__c
            FROM Provider_Application__c
            WHERE Id = :app.Id
        ];
        System.assertEquals('New', unchanged.Status__c, 'Status should stay at picklist default when verify throws');
    }

    @IsTest
    static void execute_emptyBatch_completesWithoutError() {
        clearServiceMocks();
        Test.startTest();
        System.enqueueJob(new ProviderVerificationQueueable(new List<Id>(), 0));
        Test.stopTest();
    }

    @IsTest
    static void execute_bulkTwentyOneHighRisk_singleQueueableWhenTestBatchCoversAll() {
        clearServiceMocks();
        ProviderVerificationQueueable.batchSizeForTest = 21;
        try {
            List<Provider_Application__c> apps = new List<Provider_Application__c>();
            for (Integer i = 0; i < 21; i++) {
                String npi = String.valueOf(2100000001 + (i * 2));
                apps.add(
                    new Provider_Application__c(
                        First_Name__c = 'V',
                        Last_Name__c = String.valueOf(i),
                        Email__c = 'bulk' + i + '@example.com',
                        NPI_Number__c = npi
                    )
                );
            }
            Test.startTest();
            insert apps;
            Test.stopTest();

            List<Id> ids = new List<Id>();
            for (Provider_Application__c a : apps) {
                ids.add(a.Id);
            }

            Integer verified = [
                SELECT COUNT()
                FROM Provider_Application__c
                WHERE Id IN :ids AND Status__c = 'Verified'
            ];
            System.assertEquals(21, verified, 'All IDs should verify in one slice when test batch >= count');
        } finally {
            ProviderVerificationQueueable.batchSizeForTest = null;
        }
    }

    @IsTest
    static void trigger_afterInsert_runsVerificationQueueable() {
        clearServiceMocks();
        Provider_Application__c app = newProviderApplication('7777777776');
        Test.startTest();
        insert app;
        Test.stopTest();

        Provider_Application__c updated = [
            SELECT Status__c, Risk_Tier__c
            FROM Provider_Application__c
            WHERE Id = :app.Id
        ];
        System.assertEquals('Verified', updated.Status__c);
        System.assertEquals('Low', updated.Risk_Tier__c);
    }

    private static void clearServiceMocks() {
        Application.Service.clearMock(IExceptionLogger.class);
        Application.Service.clearMock(ICredentialingService.class);
    }

    private static Provider_Application__c newProviderApplication(String npi10) {
        return new Provider_Application__c(
            First_Name__c = 'Pat',
            Last_Name__c = 'Lee',
            Email__c = 'pat.lee@example.com',
            NPI_Number__c = npi10
        );
    }

    private class ThrowingCredentialingService implements ICredentialingService {
        public CredentialingResult verify(String npiNumber) {
            throw new CalloutException('forced credentialing failure');
        }
    }

    private class CountingExceptionLogger implements IExceptionLogger {
        Integer exceptionLogCount = 0;

        public Integer getExceptionLogCount() {
            return exceptionLogCount;
        }

        public void logException(
            String recordId,
            String nestedException,
            Integer lineNumber,
            String errorMessage,
            String stackTrace,
            String exceptionType,
            String alertType,
            String className,
            String methodName,
            Id userId,
            String payload
        ) {
        }

        public void logException(
            String recordId,
            String nestedException,
            Integer lineNumber,
            String errorMessage,
            String stackTrace,
            String exceptionType,
            String alertType,
            String className,
            String methodName,
            Id userId
        ) {
        }

        public void logException(
            String recordId,
            Exception ex,
            String alertType,
            String className,
            String methodName,
            Id userId
        ) {
            exceptionLogCount++;
        }

        public void logException(List<Exception_Event__e> exceptionEvents) {
        }

        public void logException(
            Database.SaveResult saveResult,
            String alertType,
            String className,
            String methodName,
            Id userId
        ) {
        }

        public void logException(
            List<Database.SaveResult> saveResults,
            String alertType,
            String className,
            String methodName,
            Id userId
        ) {
        }

        public void logException(
            List<Database.SaveResult> saveResults,
            String alertType,
            String className,
            String methodName,
            Id userId,
            String payload
        ) {
        }

        public void logException(
            Database.UpsertResult upsertResult,
            String alertType,
            String className,
            String methodName,
            Id userId
        ) {
        }

        public void logException(
            List<Database.UpsertResult> upsertResults,
            String alertType,
            String className,
            String methodName,
            Id userId
        ) {
        }

        public void logException(
            Database.DeleteResult deleteResult,
            String alertType,
            String className,
            String methodName,
            Id userId
        ) {
        }

        public void logException(
            List<Database.DeleteResult> deleteResults,
            String alertType,
            String className,
            String methodName,
            Id userId
        ) {
        }

        public Exception_Event__e buildExceptionEvent(
            String recordId,
            List<Database.Error> errors,
            String alertType,
            String className,
            String methodName,
            Id userId
        ) {
            return null;
        }

        public Exception_Event__e buildExceptionEvent(
            String recordId,
            List<Database.Error> errors,
            String alertType,
            String className,
            String methodName,
            Id userId,
            String payload
        ) {
            return null;
        }

        public Exception_Event__e buildExceptionEvent(
            String recordId,
            String nestedException,
            Integer lineNumber,
            String errorMessage,
            String stackTrace,
            String exceptionType,
            String alertType,
            String className,
            String methodName,
            Id userId,
            String payload
        ) {
            return null;
        }
    }
}
