using './main.bicep'

// Seed for azd's Bicep provider. scripts/preProvision composes .azure/main.parameters.json
// from the root main.parameters.json and regenerates this file on every provision
// (see config/deployment/bicepparam.py). Values are read from azd environment variables;
// the defaults match the former ${VAR=default} placeholders.

param deployPostgreSql = bool(readEnvironmentVariable('DEPLOY_POSTGRESQL', 'false'))
param postgreSqlServerName = readEnvironmentVariable('POSTGRESQL_SERVER_NAME', '')
param postgreSqlDatabaseName = readEnvironmentVariable('POSTGRESQL_DATABASE_NAME', 'agentlz')
param postgreSqlVersion = readEnvironmentVariable('POSTGRESQL_VERSION', '16')
param postgreSqlTier = readEnvironmentVariable('POSTGRESQL_TIER', 'Burstable')
param postgreSqlSkuName = readEnvironmentVariable('POSTGRESQL_SKU_NAME', 'Standard_B1ms')
param postgreSqlStorageSizeGb = json(readEnvironmentVariable('POSTGRESQL_STORAGE_SIZE_GB', '32'))
param postgreSqlBackupRetentionDays = json(readEnvironmentVariable('POSTGRESQL_BACKUP_RETENTION_DAYS', '7'))
param postgreSqlHighAvailability = readEnvironmentVariable('POSTGRESQL_HIGH_AVAILABILITY', 'Disabled')
param postgreSqlGeoRedundantBackup = bool(readEnvironmentVariable('POSTGRESQL_GEO_REDUNDANT_BACKUP', 'false'))
param postgreSqlStorageAutoGrow = bool(readEnvironmentVariable('POSTGRESQL_STORAGE_AUTO_GROW', 'false'))
param postgreSqlAdministratorObjectId = readEnvironmentVariable('POSTGRESQL_ADMINISTRATOR_OBJECT_ID', '')
param postgreSqlAdministratorPrincipalName = readEnvironmentVariable('POSTGRESQL_ADMINISTRATOR_PRINCIPAL_NAME', '')
param postgreSqlAdministratorPrincipalType = readEnvironmentVariable('POSTGRESQL_ADMINISTRATOR_PRINCIPAL_TYPE', '')
param postgreSqlAllowedIpRanges = []
param existingPrivateDnsZonePostgreSqlResourceId = ''

param environmentName = readEnvironmentVariable('AZURE_ENV_NAME', '')
param location = readEnvironmentVariable('AZURE_LOCATION', '')
param applicationResourceGroupName = readEnvironmentVariable('AZURE_APP_RESOURCE_GROUP', '')
param networkResourceGroupName = readEnvironmentVariable('AZURE_NETWORK_RESOURCE_GROUP', '')
param cosmosLocation = readEnvironmentVariable('AZURE_COSMOS_LOCATION', '')
param searchServiceLocation = readEnvironmentVariable('AZURE_SEARCH_LOCATION', '')
param speechServiceLocation = readEnvironmentVariable('AZURE_SPEECH_LOCATION', '')
param deploymentTags = {}
param principalId = readEnvironmentVariable('AZURE_PRINCIPAL_ID', '')
param principalType = readEnvironmentVariable('AZURE_PRINCIPAL_TYPE', 'User')
param appConfigLabel = 'agent-lz'
param applicationId = readEnvironmentVariable('AGENTLZ_APP_ID', 'agent-lz-default')

param networkIsolation = bool(readEnvironmentVariable('NETWORK_ISOLATION', 'false'))
param allowedIpRanges = []
param privateEndpointNames = {}
param privateEndpointLocation = readEnvironmentVariable('AZURE_PE_LOCATION', '')
param privateEndpointResourceGroupName = readEnvironmentVariable('AZURE_PE_RESOURCE_GROUP_NAME', '')
param vnetAddressPrefixes = ['192.168.0.0/21']
param agentSubnetName = readEnvironmentVariable('AZURE_AGENT_SUBNET_NAME', 'agent-subnet')
param peSubnetName = readEnvironmentVariable('AZURE_PE_SUBNET_NAME', 'pe-subnet')
param applicationPeSubnetName = readEnvironmentVariable('AZURE_APPLICATION_PE_SUBNET_NAME', 'application-pe-subnet')
param azureBastionSubnetName = readEnvironmentVariable('AZURE_BASTION_SUBNET_NAME', 'AzureBastionSubnet')
param azureFirewallSubnetName = readEnvironmentVariable('AZURE_FIREWALL_SUBNET_NAME', 'AzureFirewallSubnet')
param azureFirewallManagementSubnetName = readEnvironmentVariable('AZURE_FIREWALL_MANAGEMENT_SUBNET_NAME', 'AzureFirewallManagementSubnet')
param gatewaySubnetName = readEnvironmentVariable('AZURE_GATEWAY_SUBNET_NAME', 'GatewaySubnet')
param azureAppGatewaySubnetName = readEnvironmentVariable('AZURE_APP_GATEWAY_SUBNET_NAME', 'AppGatewaySubnet')
param jumpboxSubnetName = readEnvironmentVariable('AZURE_JUMPBOX_SUBNET_NAME', 'jumpbox-subnet')
param acaEnvironmentSubnetName = readEnvironmentVariable('AZURE_ACA_ENVIRONMENT_SUBNET_NAME', 'aca-environment-subnet')
param devopsBuildAgentsSubnetName = readEnvironmentVariable('AZURE_DEVOPS_BUILD_AGENTS_SUBNET_NAME', 'devops-build-agents-subnet')
param powerPlatformSubnetName = readEnvironmentVariable('AZURE_POWER_PLATFORM_SUBNET_NAME', 'powerplatform-subnet')
param aiGatewaySubnetName = readEnvironmentVariable('AZURE_AI_GATEWAY_SUBNET_NAME', 'ai-gateway-subnet')
param agentSubnetPrefix = readEnvironmentVariable('AZURE_AGENT_SUBNET_PREFIX', '192.168.0.0/24')
param acaEnvironmentSubnetPrefix = readEnvironmentVariable('AZURE_ACA_ENVIRONMENT_SUBNET_PREFIX', '192.168.1.0/24')
param peSubnetPrefix = readEnvironmentVariable('AZURE_PE_SUBNET_PREFIX', '192.168.2.0/26')
param azureBastionSubnetPrefix = readEnvironmentVariable('AZURE_BASTION_SUBNET_PREFIX', '192.168.2.64/26')
param azureFirewallSubnetPrefix = readEnvironmentVariable('AZURE_FIREWALL_SUBNET_PREFIX', '192.168.2.128/26')
param azureFirewallManagementSubnetPrefix = readEnvironmentVariable('AZURE_FIREWALL_MANAGEMENT_SUBNET_PREFIX', '192.168.3.192/26')
param gatewaySubnetPrefix = readEnvironmentVariable('AZURE_GATEWAY_SUBNET_PREFIX', '192.168.2.192/26')
param azureAppGatewaySubnetPrefix = readEnvironmentVariable('AZURE_APP_GATEWAY_SUBNET_PREFIX', '192.168.3.0/27')
param jumpboxSubnetPrefix = readEnvironmentVariable('AZURE_JUMPBOX_SUBNET_PREFIX', '192.168.3.64/27')
param devopsBuildAgentsSubnetPrefix = readEnvironmentVariable('AZURE_DEVOPS_BUILD_AGENTS_SUBNET_PREFIX', '192.168.3.96/27')
param applicationPeSubnetPrefix = readEnvironmentVariable('AZURE_APPLICATION_PE_SUBNET_PREFIX', '192.168.3.128/26')
param powerPlatformSubnetPrefix = readEnvironmentVariable('AZURE_POWER_PLATFORM_SUBNET_PREFIX', '192.168.4.0/24')
param aiGatewaySubnetPrefix = readEnvironmentVariable('AZURE_AI_GATEWAY_SUBNET_PREFIX', '192.168.5.0/24')
param deployAgentSubnet = bool(readEnvironmentVariable('DEPLOY_AGENT_SUBNET', 'true'))
param deployPeSubnet = bool(readEnvironmentVariable('DEPLOY_PE_SUBNET', 'true'))
param deployApplicationPeSubnet = bool(readEnvironmentVariable('DEPLOY_APPLICATION_PE_SUBNET', 'true'))
param deployAzureBastionSubnet = bool(readEnvironmentVariable('DEPLOY_AZURE_BASTION_SUBNET', 'true'))
param deployAzureFirewallSubnet = json(readEnvironmentVariable('DEPLOY_AZURE_FIREWALL_SUBNET', 'null'))
param deployAzureFirewallManagementSubnet = json(readEnvironmentVariable('DEPLOY_AZURE_FIREWALL_MANAGEMENT_SUBNET', 'null'))
param deployGatewaySubnet = bool(readEnvironmentVariable('DEPLOY_GATEWAY_SUBNET', 'false'))
param deployAppGatewaySubnet = bool(readEnvironmentVariable('DEPLOY_APP_GATEWAY_SUBNET', 'true'))
param deployJumpboxSubnet = bool(readEnvironmentVariable('DEPLOY_JUMPBOX_SUBNET', 'true'))
param deployAcaEnvironmentSubnet = bool(readEnvironmentVariable('DEPLOY_ACA_ENVIRONMENT_SUBNET', 'true'))
param deployDevopsBuildAgentsSubnet = bool(readEnvironmentVariable('DEPLOY_DEVOPS_BUILD_AGENTS_SUBNET', 'true'))
param deployPowerPlatformSubnet = bool(readEnvironmentVariable('DEPLOY_POWER_PLATFORM_SUBNET', 'true'))
param deployAiGatewaySubnet = bool(readEnvironmentVariable('DEPLOY_AI_GATEWAY_SUBNET', 'true'))
param deploymentMode = readEnvironmentVariable('DEPLOYMENT_MODE', 'standalone')
param useUAI = bool(readEnvironmentVariable('USE_UAI', 'false'))
param useCAppAPIKey = false
param useZoneRedundancy = false
param enableAgenticRetrieval = bool(readEnvironmentVariable('ENABLE_AGENTIC_RETRIEVAL', 'false'))
param retrievalBackend = readEnvironmentVariable('RETRIEVAL_BACKEND', 'foundry_iq')
param foundryIqPattern = readEnvironmentVariable('FOUNDRY_IQ_PATTERN', 'azureBlob')
param foundryIqKnowledgeSourceKind = readEnvironmentVariable('FOUNDRY_IQ_KNOWLEDGE_SOURCE_KIND', 'azureBlob')
param foundryIqApiVersion = readEnvironmentVariable('FOUNDRY_IQ_API_VERSION', '2026-05-01-preview')
param foundryIqKnowledgeRetrievalBillingPlan = readEnvironmentVariable('FOUNDRY_IQ_KNOWLEDGE_RETRIEVAL_BILLING_PLAN', 'free')
param knowledgeBaseName = readEnvironmentVariable('KNOWLEDGE_BASE_NAME', 'knowledge-base')
param knowledgeBaseConnectionName = readEnvironmentVariable('KNOWLEDGE_BASE_CONNECTION_NAME', 'knowledge-base-connection')
param foundryIqKnowledgeSourceName = readEnvironmentVariable('FOUNDRY_IQ_KNOWLEDGE_SOURCE_NAME', 'knowledge-base-blob-ks')
param foundryIqSearchIndexName = readEnvironmentVariable('FOUNDRY_IQ_SEARCH_INDEX_NAME', 'agent-lz-index')
param foundryIqSemanticConfigurationName = readEnvironmentVariable('FOUNDRY_IQ_SEMANTIC_CONFIGURATION_NAME', 'default')
param foundryIqSourceDataFields = ['id', 'title', 'filepath', 'url', 'content']
param foundryIqSearchFields = ['content']
param foundryIqBaseFilter = readEnvironmentVariable('FOUNDRY_IQ_BASE_FILTER', '')
param foundryIqSecurityFieldName = readEnvironmentVariable('FOUNDRY_IQ_SECURITY_FIELD_NAME', 'metadata_security_id')
param foundryIqStorageContainerName = readEnvironmentVariable('FOUNDRY_IQ_STORAGE_CONTAINER_NAME', 'documents')
param foundryIqStorageFolderPath = readEnvironmentVariable('FOUNDRY_IQ_STORAGE_FOLDER_PATH', '')
param foundryIqIsAdlsGen2 = bool(readEnvironmentVariable('FOUNDRY_IQ_IS_ADLS_GEN2', 'false'))
param foundryIqContentExtractionMode = readEnvironmentVariable('FOUNDRY_IQ_CONTENT_EXTRACTION_MODE', 'standard')
param foundryIqAiServicesEndpoint = readEnvironmentVariable('FOUNDRY_IQ_AI_SERVICES_ENDPOINT', '')
param foundryIqIngestionPermissionOptionsJson = readEnvironmentVariable('FOUNDRY_IQ_INGESTION_PERMISSION_OPTIONS', '["rbacScope"]')
param foundryIqFilterAddOnEnabled = bool(readEnvironmentVariable('FOUNDRY_IQ_FILTER_ADD_ON_ENABLED', 'false'))
param foundryIqMaxOutputDocuments = readEnvironmentVariable('FOUNDRY_IQ_MAX_OUTPUT_DOCUMENTS', '')

param deployAiFoundry = true
param deployModelDeployments = bool(readEnvironmentVariable('DEPLOY_MODEL_DEPLOYMENTS', 'true'))
param deployAAfAgentSvc = bool(readEnvironmentVariable('DEPLOY_AAF_AGENT_SVC', 'true'))
param prepareHostedAgent = false
param deployDurableTaskScheduler = false
param durableTaskSchedulerName = null
param durableTaskHubName = readEnvironmentVariable('DURABLE_TASK_HUB_NAME', 'agent-lz')
param durableTaskSchedulerSku = readEnvironmentVariable('DURABLE_TASK_SCHEDULER_SKU', 'Consumption')
param durableTaskSchedulerCapacity = json(readEnvironmentVariable('DURABLE_TASK_SCHEDULER_CAPACITY', '1'))
param existingPrivateDnsZoneDurableTaskResourceId = readEnvironmentVariable('EXISTING_PRIVATE_DNS_ZONE_DURABLE_TASK_RESOURCE_ID', '')
param grantHostedAgentProjectManager = bool(readEnvironmentVariable('GRANT_HOSTED_AGENT_PROJECT_MANAGER', 'true'))
param grantProjectTraceEvaluationReader = bool(readEnvironmentVariable('GRANT_PROJECT_TRACE_EVALUATION_READER', 'false'))
param grantProjectProtectedTraceContentReader = bool(readEnvironmentVariable('GRANT_PROJECT_PROTECTED_TRACE_CONTENT_READER', 'false'))
param deployHostedAgent = false
param hostedAgent = {
  name: readEnvironmentVariable('HOSTED_AGENT_NAME', 'agent-app-orchestrator')
  image: readEnvironmentVariable('HOSTED_AGENT_IMAGE', 'agent-app-orchestrator')
  version: readEnvironmentVariable('HOSTED_AGENT_IMAGE_VERSION', '')
  startupCommand: readEnvironmentVariable('HOSTED_AGENT_STARTUP_COMMAND', 'python -m native.hosted')
  runtime: {
    cpu: readEnvironmentVariable('HOSTED_AGENT_CONTAINER_CPU', '2')
    memory: readEnvironmentVariable('HOSTED_AGENT_CONTAINER_MEMORY', '4Gi')
  }
  protocols: [
    {
      protocol: 'responses'
      version: readEnvironmentVariable('HOSTED_AGENT_RESPONSES_PROTOCOL_VERSION', '2.0.0')
    }
    {
      protocol: 'invocations'
      version: readEnvironmentVariable('HOSTED_AGENT_INVOCATIONS_PROTOCOL_VERSION', '1.0.0')
    }
  ]
}
param deployAiFoundrySubnet = true
param deployAppConfig = true
param additionalAppConfigurationSettings = [
  { name: 'ORCHESTRATION_HOST', value: readEnvironmentVariable('ORCHESTRATION_HOST', 'hosted'), label: 'agent-lz' }
  { name: 'APPLICATION_MODE', value: readEnvironmentVariable('APPLICATION_MODE', 'conversational'), label: 'agent-lz' }
]
param appRuntimeConfigurationMode = readEnvironmentVariable('APP_RUNTIME_CONFIGURATION_MODE', 'appConfig')
param deployAppInsights = true
param deployCosmosDb = bool(readEnvironmentVariable('DEPLOY_COSMOS_DB', 'false'))
param enableCosmosVectorSearch = false
param cosmosAccountCapabilities = ['EnableServerless']
param enableCosmosAnalyticalStorage = bool(readEnvironmentVariable('ENABLE_COSMOS_ANALYTICAL_STORAGE', 'false'))
param deployContainerApps = true
param deployContainerRegistry = true
param deployContainerEnv = true
param deployNsgs = true
param deployAzureFirewall = bool(readEnvironmentVariable('DEPLOY_AZURE_FIREWALL', 'true'))
param azureFirewallSku = readEnvironmentVariable('AZURE_FIREWALL_SKU', 'Basic')
param enableFirewallDnsProxy = bool(readEnvironmentVariable('ENABLE_FIREWALL_DNS_PROXY', 'false'))
param deployAcrTaskAgentPool = bool(readEnvironmentVariable('DEPLOY_ACR_TASK_AGENT_POOL', 'true'))
param additionalAcrTaskBuildFqdns = []
param bastionAllowedSourceIPs = []
param bastionSkuName = readEnvironmentVariable('BASTION_SKU_NAME', 'Standard')
param bastionEnableTunneling = bool(readEnvironmentVariable('BASTION_ENABLE_TUNNELING', 'false'))
param enableAcsMediaEgress = bool(readEnvironmentVariable('ENABLE_ACS_MEDIA_EGRESS', 'false'))
param publicIngress = { enabled: false }
param deployGroundingWithBing = bool(readEnvironmentVariable('DEPLOY_GROUNDING_WITH_BING', 'false'))
param deployKeyVault = bool(readEnvironmentVariable('DEPLOY_KEY_VAULT', 'true'))
param deployVmKeyVault = bool(readEnvironmentVariable('DEPLOY_VM_KEY_VAULT', 'false'))
param deployLogAnalytics = bool(readEnvironmentVariable('DEPLOY_LOG_ANALYTICS', 'true'))
param enablePrivateLogAnalytics = bool(readEnvironmentVariable('ENABLE_PRIVATE_LOG_ANALYTICS', 'true'))
param deploySearchService = bool(readEnvironmentVariable('DEPLOY_SEARCH_SERVICE', 'true'))
param deploySpeechService = bool(readEnvironmentVariable('DEPLOY_SPEECH_SERVICE', 'false'))
param speechServiceSku = readEnvironmentVariable('SPEECH_SERVICE_SKU', 'S0')
param deployStorageAccount = bool(readEnvironmentVariable('DEPLOY_STORAGE_ACCOUNT', 'true'))
param deployJumpbox = json(readEnvironmentVariable('DEPLOY_JUMPBOX', 'null'))
param deployBastion = json(readEnvironmentVariable('DEPLOY_BASTION', 'null'))
param deployNatGateway = json(readEnvironmentVariable('DEPLOY_NAT_GATEWAY', 'null'))
param existingJumpboxResourceId = readEnvironmentVariable('EXISTING_JUMPBOX_RESOURCE_ID', '')
param existingBastionResourceId = readEnvironmentVariable('EXISTING_BASTION_RESOURCE_ID', '')
param existingNatGatewayResourceId = readEnvironmentVariable('EXISTING_NAT_GATEWAY_RESOURCE_ID', '')
param existingLogAnalyticsWorkspaceResourceId = readEnvironmentVariable('EXISTING_LOG_ANALYTICS_WORKSPACE_RESOURCE_ID', '')
param existingApplicationInsightsResourceId = readEnvironmentVariable('EXISTING_APPLICATION_INSIGHTS_RESOURCE_ID', '')
param existingApplicationInsightsConnectionString = readEnvironmentVariable('EXISTING_APPLICATION_INSIGHTS_CONNECTION_STRING', '')
param allowMixedObservabilityWorkspaces = bool(readEnvironmentVariable('ALLOW_MIXED_OBSERVABILITY_WORKSPACES', 'false'))
param hubIntegrationEgressNextHopIp = readEnvironmentVariable('HUB_INTEGRATION_EGRESS_NEXT_HOP_IP', '')
param hubIntegrationExistingRouteTableResourceId = readEnvironmentVariable('HUB_INTEGRATION_EXISTING_ROUTE_TABLE_RESOURCE_ID', '')
param hubIntegrationHubVnetResourceId = readEnvironmentVariable('HUB_INTEGRATION_HUB_VNET_RESOURCE_ID', '')
param hubIntegrationCreateHubPeering = bool(readEnvironmentVariable('HUB_INTEGRATION_CREATE_HUB_PEERING', 'true'))
param hubIntegrationPeeringAllowGatewayTransit = bool(readEnvironmentVariable('HUB_INTEGRATION_PEERING_ALLOW_GATEWAY_TRANSIT', 'false'))
param hubIntegrationPeeringUseRemoteGateways = bool(readEnvironmentVariable('HUB_INTEGRATION_PEERING_USE_REMOTE_GATEWAYS', 'false'))

param existingPrivateDnsZoneCogSvcsResourceId = readEnvironmentVariable('EXISTING_PRIVATE_DNS_ZONE_COGSVCS_RESOURCE_ID', '')
param existingPrivateDnsZoneOpenAiResourceId = readEnvironmentVariable('EXISTING_PRIVATE_DNS_ZONE_OPENAI_RESOURCE_ID', '')
param existingPrivateDnsZoneAiServicesResourceId = readEnvironmentVariable('EXISTING_PRIVATE_DNS_ZONE_AISERVICES_RESOURCE_ID', '')
param existingPrivateDnsZoneSearchResourceId = readEnvironmentVariable('EXISTING_PRIVATE_DNS_ZONE_SEARCH_RESOURCE_ID', '')
param existingPrivateDnsZoneCosmosResourceId = readEnvironmentVariable('EXISTING_PRIVATE_DNS_ZONE_COSMOS_RESOURCE_ID', '')
param existingPrivateDnsZoneBlobResourceId = readEnvironmentVariable('EXISTING_PRIVATE_DNS_ZONE_BLOB_RESOURCE_ID', '')
param existingPrivateDnsZoneKeyVaultResourceId = readEnvironmentVariable('EXISTING_PRIVATE_DNS_ZONE_KEYVAULT_RESOURCE_ID', '')
param existingPrivateDnsZoneAppConfigResourceId = readEnvironmentVariable('EXISTING_PRIVATE_DNS_ZONE_APPCONFIG_RESOURCE_ID', '')
param existingPrivateDnsZoneContainerAppsResourceId = readEnvironmentVariable('EXISTING_PRIVATE_DNS_ZONE_CONTAINERAPPS_RESOURCE_ID', '')
param existingPrivateDnsZoneAcrResourceId = readEnvironmentVariable('EXISTING_PRIVATE_DNS_ZONE_ACR_RESOURCE_ID', '')
param existingPrivateDnsZoneAzureMonitorResourceId = readEnvironmentVariable('EXISTING_PRIVATE_DNS_ZONE_AZUREMONITOR_RESOURCE_ID', '')
param existingPrivateDnsZoneOmsOpsInsightsResourceId = readEnvironmentVariable('EXISTING_PRIVATE_DNS_ZONE_OMSOPSINSIGHTS_RESOURCE_ID', '')
param existingPrivateDnsZoneOdsOpsInsightsResourceId = readEnvironmentVariable('EXISTING_PRIVATE_DNS_ZONE_ODSOPSINSIGHTS_RESOURCE_ID', '')
param existingPrivateDnsZoneAzureAutomationResourceId = readEnvironmentVariable('EXISTING_PRIVATE_DNS_ZONE_AZUREAUTOMATION_RESOURCE_ID', '')
param existingPrivateDnsZoneAppInsightsResourceId = readEnvironmentVariable('EXISTING_PRIVATE_DNS_ZONE_APPINSIGHTS_RESOURCE_ID', '')
param dnsZoneLinkSuffix = readEnvironmentVariable('DNS_ZONE_LINK_SUFFIX', '')
param deployVM = bool(readEnvironmentVariable('DEPLOY_VM', 'true'))
param deploySoftware = bool(readEnvironmentVariable('DEPLOY_SOFTWARE', 'true'))

param resourceNamingMode = readEnvironmentVariable('RESOURCE_NAMING_MODE', 'caf')
param cafWorkloadName = readEnvironmentVariable('CAF_WORKLOAD_NAME', '')
param cafEnvironmentName = readEnvironmentVariable('CAF_ENVIRONMENT_NAME', '')
param cafRegionName = readEnvironmentVariable('CAF_REGION_NAME', '')
param cafInstance = readEnvironmentVariable('CAF_INSTANCE', '001')

param additionalAiFoundryProjects = []
param aiFoundryAccountCapabilityHostName = readEnvironmentVariable('AI_FOUNDRY_ACCOUNT_CAPABILITY_HOST_NAME', '')
param aiFoundryProjectCapabilityHostName = readEnvironmentVariable('AI_FOUNDRY_PROJECT_CAPABILITY_HOST_NAME', '')
param aiFoundryProjectDisplayName = null
param aiFoundryProjectDescription = null
param aiFoundryStorageSku = 'Standard_LRS'
param dbDatabaseThroughput = null

param vmAdminPassword = readEnvironmentVariable('VM_ADMIN_PASSWORD', '')
param vmSize = readEnvironmentVariable('VM_SIZE', 'Standard_D2s_v3')

param useExistingVNet = bool(readEnvironmentVariable('USE_EXISTING_VNET', 'false'))
param deploySubnets = bool(readEnvironmentVariable('DEPLOY_SUBNETS', 'true'))
param sideBySideDeploy = bool(readEnvironmentVariable('SIDE_BY_SIDE', 'true'))
param existingVnetResourceId = readEnvironmentVariable('EXISTING_VNET_RESOURCE_ID', '')
param policyManagedPrivateDns = bool(readEnvironmentVariable('POLICY_MANAGED_PRIVATE_DNS', 'false'))

param modelDeploymentList = [
  {
    name: 'chat'
    model: {
      format: 'OpenAI'
      name: 'gpt-5-nano'
      version: '2025-08-07'
    }
    sku: {
      name: 'GlobalStandard'
      capacity: 100
    }
    canonical_name: 'CHAT_DEPLOYMENT_NAME'
    apiVersion: '2025-12-01-preview'
  }
  {
    name: 'text-embedding'
    model: {
      format: 'OpenAI'
      name: 'text-embedding-3-large'
      version: '1'
    }
    sku: {
      name: 'GlobalStandard'
      capacity: 100
    }
    canonical_name: 'EMBEDDING_DEPLOYMENT_NAME'
    apiVersion: '2025-01-01-preview'
  }
]

param workloadProfiles = [
  {
    name: 'Consumption'
    workloadProfileType: 'Consumption'
  }
  {
    workloadProfileType: 'D4'
    name: 'main'
    minimumCount: 0
    maximumCount: 1
  }
]

param storageAccountContainersList = [
  {
    name: 'documents-images'
    canonical_name: 'DOCUMENTS_IMAGES_STORAGE_CONTAINER'
  }
  {
    name: 'documents'
    canonical_name: 'DOCUMENTS_STORAGE_CONTAINER'
  }
  {
    name: 'conversation-cache'
    canonical_name: 'CONVERSATION_CACHE_STORAGE_CONTAINER'
  }
  {
    name: 'conversation-documents'
    canonical_name: 'CONVERSATION_DOCUMENTS_STORAGE_CONTAINER'
  }
  {
    name: 'nl2sql'
    canonical_name: 'NL2SQL_STORAGE_CONTAINER'
  }
]

param databaseContainersList = [
  {
    name: 'conversations'
    canonical_name: 'CONVERSATIONS_DATABASE_CONTAINER'
    partitionKey: '/principal_id'
    indexingPolicy: {
      compositeIndexes: [
        [
          { path: '/isDeleted', order: 'Ascending' }
          { path: '/_ts', order: 'Descending' }
        ]
        [
          { path: '/isDeleted', order: 'Ascending' }
          { path: '/name', order: 'Ascending' }
          { path: '/_ts', order: 'Descending' }
        ]
      ]
    }
  }
  {
    name: 'datasources'
    canonical_name: 'DATASOURCES_DATABASE_CONTAINER'
    partitionKey: '/id'
  }
  {
    name: 'prompts'
    canonical_name: 'PROMPTS_CONTAINER'
    partitionKey: '/id'
  }
  {
    name: 'mcp'
    canonical_name: 'MCP_CONTAINER'
    partitionKey: '/id'
  }
]

param containerAppsList = [
  {
    name: null
    external: true
    service_name: 'orchestrator'
    profile_name: 'main'
    min_replicas: 1
    max_replicas: 1
    canonical_name: 'ORCHESTRATOR_APP'
    dapr: {
      enabled: true
    }
    roles: [
      'AppConfigurationDataReader'
      'CognitiveServicesUser'
      'CognitiveServicesOpenAIUser'
      'AcrPull'
      'CosmosDBBuiltInDataContributor'
      'SearchIndexDataReader'
      'StorageBlobDataReader'
      'KeyVaultSecretsUser'
    ]
  }
  {
    name: null
    external: true
    service_name: 'frontend'
    profile_name: 'main'
    min_replicas: 1
    max_replicas: 1
    canonical_name: 'FRONTEND_APP'
    dapr: {
      enabled: true
    }
    roles: [
      'FoundryAgentConsumer'
      'AppConfigurationDataReader'
      'AcrPull'
      'SearchIndexDataReader'
      'StorageBlobDataReader'
      'StorageBlobDelegator'
      'KeyVaultSecretsUser'
    ]
  }
  {
    name: null
    external: true
    service_name: 'dataingest'
    profile_name: 'main'
    min_replicas: 1
    max_replicas: 1
    cpu: '1.0'
    memory: '3.0Gi'
    canonical_name: 'DATA_INGEST_APP'
    dapr: {
      enabled: true
    }
    roles: [
      'AppConfigurationDataReader'
      'CognitiveServicesUser'
      'CognitiveServicesOpenAIUser'
      'CosmosDBBuiltInDataContributor'
      'AcrPull'
      'SearchIndexDataContributor'
      'StorageBlobDataContributor'
      'KeyVaultSecretsUser'
    ]
  }
]
