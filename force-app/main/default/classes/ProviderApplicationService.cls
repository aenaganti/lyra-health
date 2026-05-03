/**
 * Handles the Low Risk provisioning path: registers a Contact and Account
 * for each verified provider into the caller's Unit of Work.
 * No DML is executed here — the caller owns commitWork().
 *
 * Relationship wiring:
 *   Account  ◄──  Provider_Application__c.Account__c  (lookup, set via registerRelationship)
 *   Account  ──►  Contact.AccountId                   (set via registerNew with parent)
 *
 * fflib resolves both foreign keys after Account insert so no second DML is needed.
 */
public with sharing class ProviderApplicationService {
    public static void registerLowRiskProvision(
        List<Provider_Application__c> applications,
        fflib_ISObjectUnitOfWork uow
    ) {
        for (Provider_Application__c app : applications) {
            Account acc = new Account(Name = app.First_Name__c + ' ' + app.Last_Name__c);
            uow.registerNew(acc);

            Contact con = new Contact(
                FirstName = app.First_Name__c,
                LastName = app.Last_Name__c,
                Email = app.Email__c
            );
            uow.registerNew(con, Contact.AccountId, acc);

            // Populate Account__c on the Provider Application once acc is inserted.
            // app is already registered as registerDirty in the Queueable;
            // registerRelationship appends the field resolution to that same record.
            uow.registerRelationship(app, Provider_Application__c.Account__c, acc);
        }
    }
}