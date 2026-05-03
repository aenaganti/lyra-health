@IsTest
private class ProviderApplicationServiceTest {
    @IsTest
    static void registerLowRiskProvision_registersAccountContactAndRelationship() {
        Provider_Application__c app = newProviderApplication('1234567890');
        insert app;

        fflib_ISObjectUnitOfWork uow = Application.UnitOfWork.newInstance();
        app.Status__c = 'Verified';
        app.Risk_Tier__c = 'Low';
        app.Verification_ID__c = 'MOCK-VER';
        uow.registerDirty(app);

        ProviderApplicationService.registerLowRiskProvision(new List<Provider_Application__c>{ app }, uow);
        uow.commitWork();

        Provider_Application__c reloaded = [
            SELECT Account__c, Status__c, Risk_Tier__c
            FROM Provider_Application__c
            WHERE Id = :app.Id
        ];
        System.assertNotEquals(null, reloaded.Account__c, 'Account lookup should resolve after commit');
        Account acc = [SELECT Name FROM Account WHERE Id = :reloaded.Account__c];
        System.assertEquals('Jane Doe', acc.Name);
        System.assertEquals(
            1,
            [SELECT COUNT() FROM Contact WHERE AccountId = :reloaded.Account__c AND Email = 'jane.doe@example.com']
        );
    }

    private static Provider_Application__c newProviderApplication(String npi10) {
        return new Provider_Application__c(
            First_Name__c = 'Jane',
            Last_Name__c = 'Doe',
            Email__c = 'jane.doe@example.com',
            NPI_Number__c = npi10
        );
    }
}
