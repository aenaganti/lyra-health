/**
 * Central fflib factory registry. All service, domain, selector, and unit-of-work
 * instances are resolved here so implementations can be swapped in tests.
 */
public class Application {
    /**
     * UnitOfWork factory. SObject types must be listed in dependency order —
     * parents before children — so relationship resolution works correctly.
     */
    public static final fflib_Application.UnitOfWorkFactory UnitOfWork = new fflib_Application.UnitOfWorkFactory(
        new List<Schema.SObjectType>{
            Account.SObjectType,
            Contact.SObjectType,
            Provider_Application__c.SObjectType,
            Compliance_Task__c.SObjectType,
            Exception_Log__c.SObjectType
        }
    );

    /**
     * Service factory. Subclassed to expose clearMock() for test isolation —
     * fflib ServiceFactory mocks persist on the static field without it.
     */
    public class Services extends fflib_Application.ServiceFactory {
        public Services() {
            super(
                new Map<Type, Type>{
                    IExceptionLogger.class => ExceptionLogger.class,
                    ICredentialingService.class => MockCredentialingService.class // TESTING ONLY — swap back to CredentialingService.class before prod
                }
            );
        }

        @TestVisible
        public void clearMock(Type serviceInterfaceType) {
            m_serviceInterfaceTypeByMockService.remove(serviceInterfaceType);
        }
    }

    public static final Services Service = new Services();

    /** Selector factory — maps SObjectType to its Selector class. */
    public static final fflib_Application.SelectorFactory Selector = new fflib_Application.SelectorFactory(
        new Map<Schema.SObjectType, Type>{
            Provider_Application__c.SObjectType => ProviderApplicationSelector.class
        }
    );

    /** Domain factory — maps SObjectType to its domain Constructor class. */
    public static final fflib_Application.DomainFactory Domain = new fflib_Application.DomainFactory(
        Application.Selector,
        new Map<Schema.SObjectType, Type>{
            Provider_Application__c.SObjectType => ProviderApplicationDomain.Constructor.class
        }
    );

    public static IExceptionLogger newExceptionLogger() {
        return (IExceptionLogger) Service.newInstance(IExceptionLogger.class);
    }
}