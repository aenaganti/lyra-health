@IsTest
private class ComplianceTaskServiceTest {
    @IsTest
    static void createComplianceTasks_emptyInput_noDml() {
        ComplianceTaskService.createComplianceTasks(null);
        ComplianceTaskService.createComplianceTasks(new List<Verification_Event__e>());
        System.assertEquals(0, [SELECT COUNT() FROM Compliance_Task__c]);
    }

    @IsTest
    static void createComplianceTasks_insertsFiveTasksPerEvent() {
        Provider_Application__c app = newProviderApplication('2222222222');
        insert app;

        List<Verification_Event__e> events = new List<Verification_Event__e>{
            newEvent(app.Id, 'High')
        };

        ComplianceTaskService.createComplianceTasks(events);

        System.assertEquals(
            5,
            [SELECT COUNT() FROM Compliance_Task__c WHERE Provider_Application__c = :app.Id]
        );
        Set<String> subjects = new Set<String>();
        for (Compliance_Task__c t : [
            SELECT Subject__c
            FROM Compliance_Task__c
            WHERE Provider_Application__c = :app.Id
        ]) {
            subjects.add(t.Subject__c);
        }
        System.assert(subjects.contains('Verify NPI with NPPES Registry'));
        System.assert(subjects.contains('Confirm Board Certifications'));
    }

    @IsTest
    static void publishVerificationEvents_publishesForHighRiskPath() {
        // Even last digit → async verify stays Low and does not publish a PE; we only assert the manual publish path.
        Provider_Application__c app = newProviderApplication('3333333332');
        insert app;
        app.Risk_Tier__c = 'High';
        app.Status__c = 'Verified';

        Test.startTest();
        ComplianceTaskService.publishVerificationEvents(
            new List<Provider_Application__c>{ app },
            Application.newExceptionLogger()
        );
        Test.stopTest();

        System.assertEquals(
            5,
            [SELECT COUNT() FROM Compliance_Task__c WHERE Provider_Application__c = :app.Id]
        );
    }

    private static Provider_Application__c newProviderApplication(String npi10) {
        return new Provider_Application__c(
            First_Name__c = 'Sam',
            Last_Name__c = 'Smith',
            Email__c = 'sam.smith@example.com',
            NPI_Number__c = npi10
        );
    }

    private static Verification_Event__e newEvent(Id providerAppId, String riskTier) {
        Verification_Event__e evt = new Verification_Event__e();
        evt.Provider_Application_Id__c = String.valueOf(providerAppId);
        evt.Risk_Tier__c = riskTier;
        return evt;
    }
}
