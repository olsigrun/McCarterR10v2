using AutoMapper;
using AutoMapper.QueryableExtensions;
using Microsoft.EntityFrameworkCore;
using R10.Core.DTOs;
using R10.Core.Entities;
using R10.Core.Interfaces;
using R10.Core.Queries.Shared;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Interfaces;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Threading.Tasks;
using R10.Web.Helpers;
using R10.Web.Areas.AMS.ViewModels;
using R10.Core.Interfaces.AMS;
using R10.Web.Services.DocumentStorage;
using Microsoft.AspNetCore.Http;
using R10.Core.Identity;
using System.Security.Claims;
using R10.Core.Entities.Shared;
using R10.Core.Helpers;
using R10.Web.Services.SharePoint;
using Microsoft.Extensions.Options;
using R10.Web.Areas.Shared.Controllers;
using Microsoft.Graph;
using Microsoft.Graph.TermStore;
using R10.Web.Extensions;
using DocuSign.eSign.Model;
using ActiveQueryBuilder.View.DatabaseSchemaView;
using System.Diagnostics;
using R10.Core.Interfaces.Patent;

namespace R10.Web.Services
{
    public class QuickEmailViewModelService : IOuickEmailViewModelService
    {
        
        private readonly IQuickEmailRepository _quickEmailRepository;
        private readonly IAMSMainViewModelService _amsMainViewModelService;
        private readonly IAMSDueViewModelService _amsDueViewModelService;
        private readonly IMapper _mapper;
        private readonly IDocumentStorage _documentStorage;
        private readonly IDocumentHelper _documentHelper;
        private readonly ICPiUserSettingManager _userSettingManager;
        private readonly ClaimsPrincipal _user;
        private readonly ISystemSettings<DefaultSetting> _settings;
        private readonly ISharePointService _sharePointService;
        private readonly GraphSettings _graphSettings;
        private readonly ISharePointViewModelService _sharePointViewModelService;

        private readonly ICountryApplicationService _countryApplicationService;

        private const string Html_header = "<table style='border:1px solid silver;border-collapse:collapse;' cellspacing='2' cellpadding='2'>";
        private const string Html_footer = "</table>";
        private const string Html_TdBeg = "<td style='white-space: nowrap; border:1px solid silver; font-size: 12px'>";
        private const string Html_TdBegDate = "<td data-type='qe-date' style='white-space: nowrap; border:1px solid silver; font-size: 12px'>";
        private const string Html_TdBegNum = "<td data-type='qe-num' style='white-space: nowrap; border:1px solid silver; font-size: 12px'>";
        private const string Html_TdEnd = "</td>";

        public QuickEmailViewModelService(
            IQuickEmailRepository quickEmailRepository,
            IAMSMainViewModelService amsMainViewModelService,
            IAMSDueViewModelService amsDueViewModelService,
            IMapper mapper, IDocumentStorage documentStorage,
            IDocumentHelper documentHelper,
           ICPiUserSettingManager userSettingManager,
            ClaimsPrincipal user,
            ISystemSettings<DefaultSetting> settings,
            ISharePointService sharePointService, IOptions<GraphSettings> graphSettings, 
            ISharePointViewModelService sharePointViewModelService,
            ICountryApplicationService countryApplicationService)
        {
            _quickEmailRepository = quickEmailRepository;
            _amsMainViewModelService = amsMainViewModelService;
            _amsDueViewModelService = amsDueViewModelService;
            _mapper = mapper;
            _documentStorage = documentStorage;
            _documentHelper = documentHelper;
            _userSettingManager = userSettingManager;
            _user = user;
            _settings = settings;
            _sharePointService = sharePointService;
            _graphSettings = graphSettings.Value;
            _sharePointViewModelService = sharePointViewModelService;
            _countryApplicationService = countryApplicationService;
        }

        #region Quick Email Setup

        public IQueryable<QEDetailView> GetQuickEmails(string systemType)
        {
            return _quickEmailRepository.GetQuickEmails(systemType);
        }
        
        public async Task<QuickEmailSetupDetailViewModel> GetQuickEmailSetupById(int id)
        {
            var entity =  _quickEmailRepository.GetQuickEmailById(id);
            var viewModel = await entity.ProjectTo<QuickEmailSetupDetailViewModel>().FirstOrDefaultAsync();
            return viewModel;
        }

        public Task<QEDetailView> GetQuickEmailByName(string systemType, string templateName)
        {
            return _quickEmailRepository.GetQuickEmailByName(systemType, templateName);
        }

        public IQueryable<QERecipient> GetRecipients(int id)
        {
            var recipients = _quickEmailRepository.GetRecipients(id);
            return recipients;
        }

        public async Task<QEDataSource> GetDataSource(string systemType, string dataSourceName)
        {
            return await _quickEmailRepository.GetDataSource(systemType, dataSourceName);
        }


        #endregion

        #region Quick Email

        public async Task<ModuleMain> GetModule(int id)
        {
            var module = await _quickEmailRepository.GetModule(id);
            return module;
        }

        public async Task<ModuleMain> GetModule(string moduleCode, string subModule)
        {
            var module = await _quickEmailRepository.GetModule(moduleCode, subModule);
            return module;
        }

        public async Task<string> GetScreenName(int screenId)
        {
            var systemScreen = await _quickEmailRepository.GetSystemScreen(screenId);
            if (systemScreen != null)
                return systemScreen.ScreenName;
            else
                return string.Empty;
        }

        public async Task<string> GetScreenName(string systemType, string screenCode)
        {
            var systemScreen = await _quickEmailRepository.GetSystemScreen(systemType, screenCode);
            if (systemScreen != null)
                return systemScreen.ScreenName;
            else
                return string.Empty;
        }
        public async Task<SystemScreen> GetSystemScreen(string systemType, string screenCode)
        {
            var systemScreen = await _quickEmailRepository.GetSystemScreen(systemType, screenCode);
            return systemScreen;
        }
        public async Task<SystemScreen> GetSystemScreen(int screenId)
        {
            var systemScreen = await _quickEmailRepository.GetSystemScreen(screenId);
            return systemScreen;
        }

        public async Task<QuickEmailDetailViewModel> GetDefaultOrFirstQuickEmail(string systemType, string screenCode)
        {
            var entity = await _quickEmailRepository.GetDefaultQuickEmail(systemType, screenCode);
            var viewModel = _mapper.Map<QuickEmailDetailViewModel>(entity);
            return viewModel;
        }
        public async Task<QuickEmailDetailViewModel> GetQuickEmailById(int id)
        {
            var entity =  _quickEmailRepository.GetQuickEmailById(id);
            var viewModel = await entity.ProjectTo<QuickEmailDetailViewModel>().FirstOrDefaultAsync();
            return viewModel;
        }

        public async Task<QEPatInventionView> GetPatInvention(ParentDataStrategyParam param)
        {
            var result= await _quickEmailRepository.GetPatInvention(param.Id);
            var settings = await _settings.GetSetting();
            if (result != null && settings.IsSharePointIntegrationOn && await _sharePointViewModelService.IsAuthenticatedToSharePoint(_user))
            {
                result.Images = await GetSharePointImages(param);
            }
            return result;
        }

        public async Task<QEPatInventionAttyChangedView> GetPatInventionAttyChanged(int invId) {
            return await _quickEmailRepository.GetPatInventionAttyChanged(invId);
        }

        public async Task<QEPatCountryApplicationView> GetPatCountryApplication(ParentDataStrategyParam param)
        {
            var result = await _quickEmailRepository.GetPatCountryApplication(param.Id);
            var settings = await _settings.GetSetting();
            if (result !=null && settings.IsSharePointIntegrationOn && await _sharePointViewModelService.IsAuthenticatedToSharePoint(_user))
            {
                result.Images = await GetSharePointImages(param);
            }
            return result;
        }

        public async Task<QEPatCountryAppDeletedView> GetPatCountryAppDeleted(int appId)
        {
            return await _quickEmailRepository.GetPatCountryAppDeleted(appId);
        }

        public async Task<QEPatInventorAppAwardView> GetPatInventorAppAward(int awardId)
        {
            return await _quickEmailRepository.GetPatInventorAppAward(awardId);
        }

        public async Task<QEPatInventorDMSAwardView> GetPatInventorDMSAward(int awardId)
        {
            return await _quickEmailRepository.GetPatInventorDMSAward(awardId);
        }

        public async Task<QEPatIRLumpSumAwardView> GetPatIRLumpSumAward(int inventorInvId)
        {
            return await _quickEmailRepository.GetPatIRLumpSumAward(inventorInvId);
        }

        public async Task<QEPatIRYearlyAwardView> GetPatIRYearlyAward(int inventorInvId)
        {
            return await _quickEmailRepository.GetPatIRYearlyAward(inventorInvId);
        }

        public async Task<QEPatIRDistributionAwardView> GetPatIRDistributionAward(int distributionId)
        {
            return await _quickEmailRepository.GetPatIRDistributionAward(distributionId);
        }

        public async Task<QEPatIRFRRemunerationAwardView> GetPatIRFRRemunerationAward(int inventorInvId)
        {
            return await _quickEmailRepository.GetPatIRFRRemunerationAward(inventorInvId);
        }

        public async Task<QEPatCostTrackingView> GetPatCostTracking(int appId)
        {
            return await _quickEmailRepository.GetPatCostTracking(appId);
        }

        public async Task<QEPatCostTrackingInvView> GetPatCostTrackingInv(int costTrackInvId)
        {
            return await _quickEmailRepository.GetPatCostTrackingInv(costTrackInvId);
        }

        public async Task<QEPatActionDueView> GetPatActionDue(int actId)
        {
            return await _quickEmailRepository.GetPatActionDue(actId);
        }

        public async Task<QEPatActionDueInvView> GetPatActionDueInv(int actId)
        {
            return await _quickEmailRepository.GetPatActionDueInv(actId);
        }

        public async Task<QEPatActionDueDeletedView> GetPatActionDueDeleted(int actId)
        {
            return await _quickEmailRepository.GetPatActionDueDeleted(actId);
        }

        public async Task<QEPatActionDueInvDeletedView> GetPatActionDueInvDeleted(int actId)
        {
            return await _quickEmailRepository.GetPatActionDueInvDeleted(actId);
        }

        public async Task<QEPatActionDueDateView> GetPatActionDueDate(int ddId)
        {
            return await _quickEmailRepository.GetPatActionDueDate(ddId);
        }

        public async Task<QEPatActionDueDateInvView> GetPatActionDueDateInv(int ddId)
        {
            return await _quickEmailRepository.GetPatActionDueDateInv(ddId);
        }

        public async Task<QEPatActionDueDateDedocketView> GetPatActionDueDateDedocket(int deDocketId)
        {
            return await _quickEmailRepository.GetPatActionDueDateDedocket(deDocketId);
        }

        public async Task<QEPatActionDueDateInvDedocketView> GetPatActionDueDateInvDedocket(int deDocketInvId)
        {
            return await _quickEmailRepository.GetPatActionDueDateInvDedocket(deDocketInvId);
        }

        public async Task<QEPatActionDueDateDelegationView> QEPatActionDueDateDelegation(int delegationId)
        {
            return await _quickEmailRepository.QEPatActionDueDateDelegation(delegationId);
        }

        public async Task<QEPatActionDueDateInvDelegationView> QEPatActionDueDateInvDelegation(int delegationId)
        {
            return await _quickEmailRepository.QEPatActionDueDateInvDelegation(delegationId);
        }

        public async Task<QEPatActionDueDateDelegationView> QEPatActionDueDateReassignedDelegation(int delegationId)
        {
            return await _quickEmailRepository.QEPatActionDueDateReassignedDelegation(delegationId);
        }

        public async Task<QEPatActionDueDateInvDelegationView> QEPatActionDueDateInvReassignedDelegation(int delegationId)
        {
            return await _quickEmailRepository.QEPatActionDueDateInvReassignedDelegation(delegationId);
        }

        public async Task<QEPatActionDueDateDelegationView> QEPatActionDueDateDeletedDelegation(int delegationId) {
            return await _quickEmailRepository.QEPatActionDueDateDeletedDelegation(delegationId);
        }

        public async Task<QEPatActionDueDateInvDelegationView> QEPatActionDueDateInvDeletedDelegation(int delegationId)
        {
            return await _quickEmailRepository.QEPatActionDueDateInvDeletedDelegation(delegationId);
        }

        public async Task<QEPatSearchView> GetPatSearchNotifyLog(int searchId) {
            return await _quickEmailRepository.GetPatSearchNotifyLog(searchId);
        }

        public async Task<QEPatCountryApplicationImageView> GetPatCountryApplicationImage(ParentDataStrategyParam param)
        {
            var settings = await _settings.GetSetting();
            if (settings.IsSharePointIntegrationOn) {
                if (await _sharePointViewModelService.IsAuthenticatedToSharePoint(_user)) {
                    var parent = await _quickEmailRepository.GetPatCountryApplication(param.ImageParentId);
                    var graphClient = _sharePointService.GetGraphClient();
                    var driveItem = await graphClient.GetSiteDriveItem(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, param.SharePointDocLibrary, param.StringId);
                    if (driveItem != null)
                    {
                        var result = new QEPatCountryApplicationImageView
                        {
                            CaseNumber = parent.CaseNumber,
                            Country = parent.Country,
                            SubCase = parent.SubCase,
                            CaseType = parent.CaseType,
                            ApplicationStatus = parent.ApplicationStatus,
                            AppTitle = parent.AppTitle,
                            AppNumber = parent.AppNumber,
                            PubNumber = parent.PubNumber,
                            PatNumber = parent.PatNumber,
                            FilDate = parent.FilDate,
                            PubDate = parent.PubDate,
                            IssDate = parent.IssDate,
                            UserFileName = driveItem.Name,
                            ImageDate = driveItem.CreatedDateTime.Value.DateTime
                        };
                        return result;
                    }
                }
                return null;
            }
            return await _quickEmailRepository.GetPatCountryApplicationImage(param.Id);
        }

        public async Task<QEPatActionImageView> GetPatActionImage(ParentDataStrategyParam param)
        {
            var settings = await _settings.GetSetting();
            if (settings.IsSharePointIntegrationOn)
            {
                if (await _sharePointViewModelService.IsAuthenticatedToSharePoint(_user))
                {
                    var parent = await _quickEmailRepository.GetPatCountryApplication(param.ImageParentId);
                    var graphClient = _sharePointService.GetGraphClient();
                    var driveItem = await graphClient.GetSiteDriveItem(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, param.SharePointDocLibrary, param.StringId);
                    if (driveItem != null)
                    {
                        var result = new QEPatActionImageView
                        {
                            CaseNumber = parent.CaseNumber,
                            Country = parent.Country,
                            SubCase = parent.SubCase,
                            CaseType = parent.CaseType,
                            ApplicationStatus = parent.ApplicationStatus,
                            AppTitle = parent.AppTitle,
                            AppNumber = parent.AppNumber,
                            PubNumber = parent.PubNumber,
                            PatNumber = parent.PatNumber,
                            FilDate = parent.FilDate,
                            PubDate = parent.PubDate,
                            IssDate = parent.IssDate,
                            UserFileName = driveItem.Name,
                            ImageDate = driveItem.CreatedDateTime.Value.DateTime
                        };
                        return result;
                    }
                }
                return null;
            }
            return await _quickEmailRepository.GetPatActionImage(param.Id);
        }

        public async Task<QEPatActionInvImageView> GetPatActionInvImage(ParentDataStrategyParam param)
        {
            var settings = await _settings.GetSetting();
            if (settings.IsSharePointIntegrationOn)
            {
                if (await _sharePointViewModelService.IsAuthenticatedToSharePoint(_user))
                {
                    var parent = await _quickEmailRepository.GetPatInvention(param.ImageParentId);
                    var graphClient = _sharePointService.GetGraphClient();
                    var driveItem = await graphClient.GetSiteDriveItem(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, param.SharePointDocLibrary, param.StringId);
                    if (driveItem != null)
                    {
                        var result = new QEPatActionInvImageView
                        {
                            CaseNumber = parent.CaseNumber,
                            DisclosureStatus = parent.DisclosureStatus,
                            InvTitle = parent.InvTitle,
                            UserFileName = driveItem.Name,
                            ImageDate = driveItem.CreatedDateTime.Value.DateTime
                        };
                        return result;
                    }
                }
                return null;
            }
            return await _quickEmailRepository.GetPatActionInvImage(param.Id);
        }

        public async Task<QETmkTrademarkView> GetTmkTrademark(ParentDataStrategyParam param)
        {
            var result = await _quickEmailRepository.GetTmkTrademark(param.Id);
            var settings = await _settings.GetSetting();
            if (result != null && settings.IsSharePointIntegrationOn && await _sharePointViewModelService.IsAuthenticatedToSharePoint(_user))
            {
                result.Images = await GetSharePointImages(param);
            }
            return result;
        }

        public async Task<QETmkCostTrackingView> GetTmkCostTracking(int costTrackId)
        {
            return await _quickEmailRepository.GetTmkCostTracking(costTrackId);
        }

        public async Task<QETmkActionDueView> GetTmkActionDue(int actId)
        {
            return await _quickEmailRepository.GetTmkActionDue(actId);
        }

        public async Task<QETmkActionDueDeletedView> GetTmkActionDueDeleted(int actId)
        {
            return await _quickEmailRepository.GetTmkActionDueDeleted(actId);
        }

        public async Task<QETmkActionDueDateView> GetTmkActionDueDate(int ddId)
        {
            return await _quickEmailRepository.GetTmkActionDueDate(ddId);
        }

        public async Task<QETmkActionDueDateDedocketView> GetTmkActionDueDateDedocket(int deDocketId)
        {
            return await _quickEmailRepository.GetTmkActionDueDateDedocket(deDocketId);
        }

        public async Task<QETmkConflictView> GetTmkConflict(int conflictId)
        {
            return await _quickEmailRepository.GetTmkConflict(conflictId);
        }

        public async Task<QETmkImageView> GetTmkImage(ParentDataStrategyParam param)
        {
            var settings = await _settings.GetSetting();
            if (settings.IsSharePointIntegrationOn)
            {
                if (await _sharePointViewModelService.IsAuthenticatedToSharePoint(_user))
                {
                    var parent = await _quickEmailRepository.GetTmkTrademark(param.ImageParentId);
                var graphClient = _sharePointService.GetGraphClient();
                var driveItem = await graphClient.GetSiteDriveItem(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, param.SharePointDocLibrary, param.StringId);
                if (driveItem != null)
                {
                    var result = new QETmkImageView
                    {
                        CaseNumber = parent.CaseNumber,
                        Country = parent.Country,
                        SubCase = parent.SubCase,
                        CaseType = parent.CaseType,
                        TrademarkStatus = parent.TrademarkStatus,
                        TrademarkName = parent.TrademarkName,
                        AppNumber = parent.AppNumber,
                        PubNumber = parent.PubNumber,
                        RegNumber = parent.RegNumber,
                        FilDate = parent.FilDate,
                        PubDate = parent.PubDate,
                        RegDate = parent.RegDate,
                        UserFileName = driveItem.Name,
                        ImageDate = driveItem.CreatedDateTime.Value.DateTime
                    };
                    return result;
                }
                }
                return null;
            }
            return await _quickEmailRepository.GetTmkImage(param.Id);
        }

        public async Task<QETmkActionImageView> GetTmkActionImage(ParentDataStrategyParam param)
        {
            var settings = await _settings.GetSetting();
            if (settings.IsSharePointIntegrationOn)
            {
                if (await _sharePointViewModelService.IsAuthenticatedToSharePoint(_user))
                {
                    var parent = await _quickEmailRepository.GetTmkTrademark(param.ImageParentId);
                    var graphClient = _sharePointService.GetGraphClient();
                    var driveItem = await graphClient.GetSiteDriveItem(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, param.SharePointDocLibrary, param.StringId);
                    if (driveItem != null)
                    {
                        var result = new QETmkActionImageView
                        {
                            CaseNumber = parent.CaseNumber,
                            Country = parent.Country,
                            SubCase = parent.SubCase,
                            CaseType = parent.CaseType,
                            TrademarkStatus = parent.TrademarkStatus,
                            TrademarkName = parent.TrademarkName,
                            AppNumber = parent.AppNumber,
                            PubNumber = parent.PubNumber,
                            RegNumber = parent.RegNumber,
                            FilDate = parent.FilDate,
                            PubDate = parent.PubDate,
                            RegDate = parent.RegDate,
                            UserFileName = driveItem.Name,
                            ImageDate = driveItem.CreatedDateTime.Value.DateTime
                        };
                        return result;
                    }
                }

                return null;
            }
            return await _quickEmailRepository.GetTmkActionImage(param.Id);
        }

        public async Task<QETmkTrademarkDeletedView> GetTmkTrademarkDeleted(int tmkId) {
            return await _quickEmailRepository.GetTmkTrademarkDeleted(tmkId);
        }

        public async Task<QETmkTrademarkAttyChangedView> GetTmkTrademarkAttyChanged(int tmkId)
        {
            return await _quickEmailRepository.GetTmkTrademarkAttyChanged(tmkId);
        }

        public async Task<QETmkActionDueDateDelegationView> QETmkActionDueDateDelegation(int delegationId)
        {
            return await _quickEmailRepository.QETmkActionDueDateDelegation(delegationId);
        }

        public async Task<QETmkActionDueDateDelegationView> QETmkActionDueDateReassignedDelegation(int delegationId)
        {
            return await _quickEmailRepository.QETmkActionDueDateReassignedDelegation(delegationId);
        }

        public async Task<QETmkActionDueDateDelegationView> QETmkActionDueDateDeletedDelegation(int delegationId) {
            return await _quickEmailRepository.QETmkActionDueDateDeletedDelegation(delegationId);
        }

        public async Task<QEGmMatterView> GetGmMatter(ParentDataStrategyParam param)
        {
            var result =  await _quickEmailRepository.GetGmMatter(param.Id);
            var settings = await _settings.GetSetting();
            if (result != null && settings.IsSharePointIntegrationOn && await _sharePointViewModelService.IsAuthenticatedToSharePoint(_user))
            {
                result.Images = await GetSharePointImages(param);
            }
            return result;
        }

        public async Task<QEGmCostTrackingView> GetGmCostTracking(int costTrackId)
        {
            return await _quickEmailRepository.GetGmCostTracking(costTrackId);
        }

        public async Task<QEGmActionDueView> GetGmActionDue(int actId)
        {
            return await _quickEmailRepository.GetGmActionDue(actId);
        }

        public async Task<QEGmActionDueDeletedView> GetGmActionDueDeleted(int actId)
        {
            return await _quickEmailRepository.GetGmActionDueDeleted(actId);
        }

        public async Task<QEGmMatterDeletedView> GetGmMatterDeleted(int matId)
        {
            return await _quickEmailRepository.GetGmMatterDeleted(matId);
        }

        public async Task<QEGmActionDueDateView> GetGmActionDueDate(int ddId)
        {
            return await _quickEmailRepository.GetGmActionDueDate(ddId);
        }

        public async Task<QEGmImageView> GetGmImage(ParentDataStrategyParam param)
        {
            var settings = await _settings.GetSetting();
            if (settings.IsSharePointIntegrationOn)
            {
                if (await _sharePointViewModelService.IsAuthenticatedToSharePoint(_user))
                {
                    var parent = await _quickEmailRepository.GetGmMatter(param.ImageParentId);
                    var graphClient = _sharePointService.GetGraphClient();
                    var driveItem = await graphClient.GetSiteDriveItem(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, param.SharePointDocLibrary, param.StringId);
                    if (driveItem != null)
                    {
                        var result = new QEGmImageView
                        {
                            CaseNumber = parent.CaseNumber,
                            SubCase = parent.SubCase,
                            MatterType = parent.MatterType,
                            MatterStatus = parent.MatterStatus,
                            MatterTitle = parent.MatterTitle,
                            MatterNumber = parent.MatterNumber,
                            UserFileName = driveItem.Name,
                            ImageDate = driveItem.CreatedDateTime.Value.DateTime
                        };
                        return result;
                    }
                }
                return null;
            }
            return await _quickEmailRepository.GetGmImage(param.Id);
        }

        public async Task<QEGmActionImageView> GetGmActionImage(ParentDataStrategyParam param)
        {
            var settings = await _settings.GetSetting();
            if (settings.IsSharePointIntegrationOn)
            {
                if (await _sharePointViewModelService.IsAuthenticatedToSharePoint(_user))
                {
                    var parent = await _quickEmailRepository.GetGmMatter(param.ImageParentId);
                    var graphClient = _sharePointService.GetGraphClient();
                    var driveItem = await graphClient.GetSiteDriveItem(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, param.SharePointDocLibrary, param.StringId);
                    if (driveItem != null)
                    {
                        var result = new QEGmActionImageView
                        {
                            CaseNumber = parent.CaseNumber,
                            SubCase = parent.SubCase,
                            MatterType = parent.MatterType,
                            MatterStatus = parent.MatterStatus,
                            MatterTitle = parent.MatterTitle,
                            MatterNumber = parent.MatterNumber,
                            UserFileName = driveItem.Name,
                            ImageDate = driveItem.CreatedDateTime.Value.DateTime
                        };
                        return result;
                    }
                }
                return null;
            }
            return await _quickEmailRepository.GetGmActionImage(param.Id);
        }

        public async Task<QEGmActionDueDateDelegationView> QEGmActionDueDateDelegation(int delegationId) {
            return await _quickEmailRepository.QEGmActionDueDateDelegation(delegationId);
        }

        public async Task<QEGmActionDueDateDelegationView> QEGmActionDueDateDeletedDelegation(int delegationId)
        {
            return await _quickEmailRepository.QEGmActionDueDateDeletedDelegation(delegationId);
        }

        public async Task<QEGmActionDueDateDelegationView> QEGmActionDueDateReassignedDelegation(int delegationId)
        {
            return await _quickEmailRepository.QEGmActionDueDateReassignedDelegation(delegationId);
        }

        public async Task<QEDmsDisclosureView> GetDmsDisclosure(int dmsId)
        {
            return await _quickEmailRepository.GetDmsDisclosure(dmsId);
        }
        public async Task<QEDmsDisclosureReviewView> GetDmsDisclosureReview(int dmsId)
        {
            return await _quickEmailRepository.GetDmsDisclosureReview(dmsId);
        }
        public async Task<QEDmsActionDueView> GetDmsActionDue(int actId)
        {
            return await _quickEmailRepository.GetDmsActionDue(actId);
        }

        public async Task<QEDmsActionDueDateView> GetDmsActionDueDate(int ddId)
        {
            return await _quickEmailRepository.GetDmsActionDueDate(ddId);
        }

        public async Task<QEDmsActionDueDateDelegationView> QEDmsActionDueDateDelegation(int delegationId)
        {
            return await _quickEmailRepository.QEDmsActionDueDateDelegation(delegationId);
        }

        public async Task<QEGmActionDueDateDedocketView> GetGmActionDueDateDedocket(int deDocketId) {
            return await _quickEmailRepository.GetGmActionDueDateDedocket(deDocketId);
        }

        public async Task<QEAmsMainViewModel> GetAmsMain(int annId, MapperConfiguration config)
        {
            return await _amsMainViewModelService.CreateViewModel<QEAmsMainViewModel>(annId, config);
        }

        public async Task<QEAmsDueViewModel> GetAmsDue(int dueId, MapperConfiguration config)
        {
            return await _amsDueViewModelService.CreateViewModel<QEAmsDueViewModel>(dueId, config);
        }

        public async Task<QETmcClearanceView> GetTmcClearance(int tmcId)
        {
            return await _quickEmailRepository.GetTmcClearance(tmcId);
        }

        public async Task<QEPacClearanceView> GetPatClearance(int pacId)
        {
            return await _quickEmailRepository.GetPatClearance(pacId);
        }

        public async Task<object> GetPatCountryApplicationDocResponsible(ParentDataStrategyParam param)
        {            
            var settings = await _settings.GetSetting();
            if (settings.IsSharePointIntegrationOn)
            {
                return await _quickEmailRepository.GetPatCountryApplicationDocResponsible(0, param.StringId);
            }
            return await _quickEmailRepository.GetPatCountryApplicationDocResponsible(param.Id, string.Empty);
        }
        public async Task<object> GetPatCountryApplicationDocResponsibleReassigned(ParentDataStrategyParam param)
        {       
            var settings = await _settings.GetSetting();
            if (settings.IsSharePointIntegrationOn)
            {
                return await _quickEmailRepository.GetPatCountryApplicationDocResponsibleReassigned(0, param.StringId);
            }
            return await _quickEmailRepository.GetPatCountryApplicationDocResponsibleReassigned(param.Id, string.Empty);
        }

        public async Task<object> GetTmkTrademarkDocResponsible(ParentDataStrategyParam param)
        {            
            var settings = await _settings.GetSetting();
            if (settings.IsSharePointIntegrationOn)
            {
                return await _quickEmailRepository.GetTmkTrademarkDocResponsible(0, param.StringId);
            }
            return await _quickEmailRepository.GetTmkTrademarkDocResponsible(param.Id, string.Empty);
        }
        public async Task<object> GetTmkTrademarkDocResponsibleReassigned(ParentDataStrategyParam param)
        {            
            var settings = await _settings.GetSetting();
            if (settings.IsSharePointIntegrationOn)
            {
                return await _quickEmailRepository.GetTmkTrademarkDocResponsibleReassigned(0, param.StringId);
            }
            return await _quickEmailRepository.GetTmkTrademarkDocResponsibleReassigned(param.Id, string.Empty);
        }

        public async Task<object> GetGmMatterDocResponsible(ParentDataStrategyParam param)
        {            
            var settings = await _settings.GetSetting();
            if (settings.IsSharePointIntegrationOn)
            {
                return await _quickEmailRepository.GetGmMatterDocResponsible(0, param.StringId);
            }
            return await _quickEmailRepository.GetGmMatterDocResponsible(param.Id, string.Empty);
        }
        public async Task<object> GetGmMatterDocResponsibleReassigned(ParentDataStrategyParam param)
        {            
            var settings = await _settings.GetSetting();
            if (settings.IsSharePointIntegrationOn)
            {
                return await _quickEmailRepository.GetGmMatterDocResponsibleReassigned(0, param.StringId);
            }
            return await _quickEmailRepository.GetGmMatterDocResponsibleReassigned(param.Id, string.Empty);
        }

        public async Task<List<QEFieldListDTO>> GetCustomFieldData(int dataSourceID, int parentId)
        {
            return await _quickEmailRepository.GetCustomFieldData(dataSourceID, parentId);
        }

        public async Task<List<QERecipient>> GetDefaultRecipients(int id, string sendAs)
        {
            var recipients = await _quickEmailRepository.GetRecipients(id).Where(e => e.SendAs == sendAs && e.IsDefault == true)
                .OrderBy(o => o.OrderOfEntry).ToListAsync();
            return recipients;
        }

        public Task<List<QERecipient>> GetDefaultToRecipients(int id)
        {
            var recipients = _quickEmailRepository.GetRecipients(id).Where(e => e.SendAs == "To" && e.IsDefault == true)
                .OrderBy(o => o.OrderOfEntry).ToListAsync();
            return recipients;
        }

        public Task<List<QERecipient>> GetDefaultCopyToRecipients(int id)
        {
            var recipients = _quickEmailRepository.GetRecipients(id).Where(e => e.SendAs == "Copy to" && e.IsDefault == true)
                .OrderBy(o => o.OrderOfEntry).ToListAsync();
            return recipients;
        }

        public async Task<List<QERecipient>> GetRecipients(int id, string sendAs)
        {
            var recipients = await _quickEmailRepository.GetRecipients(id).Where(e => e.SendAs == sendAs)
                .OrderBy(o => o.OrderOfEntry).ToListAsync();
            return recipients;
        }

        public async Task<string> GetRecipientEmail(string roleLink, QERoleSource roleSource)
        {
            var email = await _quickEmailRepository.GetRecipientEmail(roleLink, roleSource);
            return email;
        }

        public async Task<Dictionary<string, string>> GetRecipientNameAndEmail(string roleLink, QERoleSource roleSource) {
            var email = await _quickEmailRepository.GetRecipientNameAndEmail(roleLink, roleSource);
            return email;
        }

        public async Task<List<QERecipientRoleDTO>> GetRecipientRole(string roleLink, string sourceSql)
        {
            var recipients = await _quickEmailRepository.GetRecipientRole(roleLink, sourceSql);
            return recipients;
        }

        public async Task<List<QuickEmailImageLinkViewModel>> GetImages(string imageTable, int parentId)
        {
            var images = await _quickEmailRepository.GetImages(imageTable, parentId).ProjectTo<QuickEmailImageLinkViewModel>().ToListAsync();

            if (await IsUserRestrictedFromPrivateDocuments())
                images = images.Where(i => !(i.IsPrivate ?? false) || i.CreatedBy == _user.GetUserName()).ToList();
            return images;
        }

        public async Task<List<QuickEmailImageLinkViewModel>> GetExistImages(string imageTable, int parentId,string systemName)
        {
            var images = await GetImages(imageTable, parentId);

            foreach (var image in images)
            {
                string imagesPath = _documentStorage.GetFilePath(systemName, image.FilePath, ImageHelper.CPiSavedFileType.DocMgt);
                image.IsFileExists = await _documentStorage.IsFileExists(imagesPath);
                if (string.IsNullOrEmpty(image.ThumbnailFile))
                   image.ThumbnailFile = ImageHelper.GetThumbnailIcon(image.FilePath,image.ThumbnailFile);
            }
            return images.Where(i => i.IsFileExists == true).ToList();
        }

        public async Task<List<QuickEmailImageLinkViewModel>> GetImagesByFolderId(int folderId)
        {
            var docDocuments = _quickEmailRepository.GetDocDocuments().Where(d => d.FolderId == folderId);

            if (await IsUserRestrictedFromPrivateDocuments())
                docDocuments = docDocuments.Where(d => !(d.IsPrivate) || (string.IsNullOrEmpty(d.CreatedBy) && d.CreatedBy == _user.GetUserName()));

            return await docDocuments.Select(doc => new QuickEmailImageLinkViewModel
            {
                ItemId = doc.DocFile == null ? null : doc.DocFile.DriveItemId,
                ImageTitle = doc.DocName,
                FilePath = doc.DocFile == null ? null : doc.DocFile.DocFileName,
                ThumbnailFile = "",
                IncludeInWorkflow = doc.IncludeInWorkflow,
                IsPrivate = doc.IsPrivate,
                Send = false
            }).ToListAsync();
        }

        public async Task<MemoryStream?> ImageToStream(string systemName, string imagePath)
        {
            var sourceFile = _documentStorage.GetFilePath(systemName, imagePath, ImageHelper.CPiSavedFileType.DocMgt);
            return await _documentStorage.GetFileStream(sourceFile);
        }

        public async Task CopyAttachmentToTemporaryFolder(string systemName, string imagePath, string destinationPath, string? itemId, string? docLibrary)
        {
            var sourceStream = new MemoryStream();

            var settings = await _settings.GetSetting();

            if (settings.IsSharePointIntegrationOn) {
                //var graphClient = _sharePointService.GetGraphClient();
                var graphClient = _sharePointService.GetGraphClientByClientCredentials();
                var stream = await graphClient.DownloadSiteDriveItem(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, docLibrary, itemId);
                if (stream != null)
                {
                    stream.CopyTo(sourceStream);
                }
            }
            else
            {
                var sourceFile = _documentStorage.GetFilePath(systemName, imagePath, ImageHelper.CPiSavedFileType.QELoggedImage);
                sourceStream = await _documentStorage.GetFileStream(sourceFile);
            }

            if (sourceStream != null)
            {
                sourceStream.Position = 0;
                using (var fileStream = System.IO.File.Create(destinationPath))
                {
                    sourceStream.CopyTo(fileStream);
                }
            }
        }

        public async Task LogEmailImageAttachmentFromStream(QELog qeLog, MemoryStream sourceStream, string newFileName, string newThumbNail)
        {
            await _documentHelper.LogEmailImageAttachmentFromStream(qeLog, sourceStream, newFileName, newThumbNail);
        }

        public async Task LogEmailImageAttachment(QELog qeLog, string sourceFile, string newFileName, string newThumbNail) {
            await _documentHelper.LogEmailImageAttachment(qeLog, sourceFile, newFileName, newThumbNail);
        }

        public async Task LogEmailUploadedAttachment(QELog qeLog, IFormFile file, string newFileName, string newThumbNail)
        {
            var settings = await _settings.GetSetting();
            if (settings.IsSharePointIntegrationOn)
            {
                using (var stream = new MemoryStream())
                {
                    file.CopyTo(stream);

                    var sharePointSystemFolder = _sharePointViewModelService.GetDocLibraryFromSystemTypeCode(qeLog.SystemType);
                    var screenCode = qeLog.ScreenCode.Split("-");
                    var sharePointFolder = await _sharePointViewModelService.GetFolders(screenCode[0], qeLog.DataKeyValue, qeLog.SystemType);

                    if (sharePointFolder != null)
                    {
                        var folders = new List<string> { sharePointSystemFolder };
                        folders.AddRange(SharePointViewModelService.GetDocumentFolders(sharePointFolder.Folder, sharePointFolder.RecKey));
                        stream.Position = 0;

                        //var graphClient = _sharePointService.GetGraphClient();
                        var graphClient = _sharePointService.GetGraphClientByClientCredentials();
                        var result = await graphClient.UploadSiteFile(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.QELog, folders, stream, file.FileName);
                        qeLog.ItemId = result.DriveItemId;
                    }
                }
            }
            else
            {
                await _documentHelper.LogEmailUploadedAttachment(qeLog, file, newFileName, newThumbNail);
            }
            
        }

        #endregion

        public async Task<bool> IsUserRestrictedFromPrivateDocuments()
        {
            var settings = await _settings.GetSetting();
            if (!settings.IsRestrictPrivateDocAccessOn)
                return false;

            var userAccountSettings = await _userSettingManager.GetUserSetting<UserAccountSettings>(_user.GetUserIdentifier());
            if (userAccountSettings?.RestrictPrivateDocuments == null)
                return false;
            return userAccountSettings.RestrictPrivateDocuments;
        }

        private List<string> GetDocumentFolders(string docLibraryFolder, string recKey)
        {
            recKey = recKey.Replace("/", "");
            var recKeys = recKey.Split("~").ToList();
            var folders = new List<string> { docLibraryFolder };
            folders.AddRange(recKeys);
            return folders;
        }

        private async Task<string> GetSharePointImages(ParentDataStrategyParam param) {

            var graphClient = _sharePointService.GetGraphClient();
            var folders = GetDocumentFolders(param.SharePointDocLibraryFolder, param.SharePointRecKey);
            var images = "";

            var docs = await graphClient.GetSiteDocuments(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, param.SharePointDocLibrary, folders);

            var canViewPublicOnly = await IsUserRestrictedFromPrivateDocuments();
            if (canViewPublicOnly)
            {
                docs = docs.Where(d => !(d.DriveItem.ListItem.Fields.AdditionalData != null &&
                                                 d.DriveItem.ListItem.Fields.AdditionalData.ContainsKey("IsPrivate") &&
                                                 Convert.ToBoolean(d.DriveItem.ListItem.Fields.AdditionalData["IsPrivate"].ToString())) ||
                             d.DriveItem.CreatedBy.User.AdditionalData["email"] == _user.GetEmail().ToLower()
                         ).ToList();
            }

            if (docs.Any())
            {
                foreach (var item in docs)
                {
                    DateTime? date = item.DriveItem.CreatedDateTime.HasValue ? item.DriveItem.CreatedDateTime.Value.DateTime : null;
                    var row = $"<tr>{Html_TdBeg}{item.DriveItem.Name}{Html_TdEnd}{Html_TdBeg}{date.FormatToDisplay()}{Html_TdEnd}</tr>";
                    images += row;
                }
                images = $"{Html_header}<thead><tr>{Html_TdBeg}Image Title{Html_TdEnd}{Html_TdBegDate}Date{Html_TdEnd}</tr></thead><tbody>{images}</tbody>{Html_footer}";
            }
            return images;
        }

    }
}
