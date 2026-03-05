using AutoMapper.QueryableExtensions;
using Kendo.Mvc.UI;
using Microsoft.EntityFrameworkCore;
using R10.Core.DTOs;
using R10.Core.Entities.Patent;
using R10.Core.Interfaces.Patent;
using R10.Web.Areas.Patent.ViewModels;
using R10.Web.Areas.Shared.ViewModels;
using R10.Web.Extensions;
using R10.Web.Helpers;
using R10.Web.Interfaces;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Linq.Expressions;
using System.Threading.Tasks;
using Kendo.Mvc;
using R10.Core.Interfaces;
using R10.Core.Entities;
using R10.Core;
using R10.Core.Helpers;
using R10.Web.Services.SharePoint;
using R10.Web.Services;
using Microsoft.Extensions.Options;
using R10.Web.Areas.Shared.ViewModels.SharePoint;
using ActiveQueryBuilder.View;
using Kendo.Mvc.Extensions;
using System.ComponentModel;
using R10.Core.Entities.Documents;

namespace R10.Web.Areas.Patent.Services
{
    public class CountryApplicationViewModelService : ICountryApplicationViewModelService
    {
        private readonly ICountryApplicationService _applicationService;
        private readonly IInventionService _inventionService;
        private readonly IRTSService _rtsService;
        private readonly IApplicationDbContext _repository;
        private readonly ISystemSettings<PatSetting> _settings;
        private readonly IDocumentService _docService;
        private readonly IEntityService<PatDisclosureStatus> _disclosureStatusService;
        private readonly ISharePointService _sharePointService;
        private readonly GraphSettings _graphSettings;
        private readonly IWorkflowViewModelService _workflowViewModelService;

        public CountryApplicationViewModelService(ICountryApplicationService applicationService,
                                                  IInventionService inventionService,
                                                  IRTSService rtsService,
                                                  IApplicationDbContext repository,
                                                  ISystemSettings<PatSetting> settings,
                                                  IDocumentService docService,
                                                  IEntityService<PatDisclosureStatus> disclosureStatusService,
                                                  ISharePointService sharePointService, IOptions<GraphSettings> graphSettings,
                                                  IWorkflowViewModelService workflowViewModelService)
        {
            _applicationService = applicationService;
            _rtsService = rtsService;
            _inventionService = inventionService;
            _repository = repository;
            _settings = settings;
            _docService = docService;
            _disclosureStatusService = disclosureStatusService;
            _sharePointService = sharePointService;
            _graphSettings = graphSettings.Value;
            _workflowViewModelService = workflowViewModelService;
        }

        public IQueryable<CountryApplication> AddCriteria(IQueryable<CountryApplication> applications, List<QueryFilterViewModel> mainSearchFilters)
        {
            if (mainSearchFilters.Count > 0)
            {
                var settings = _settings.GetSetting().GetAwaiter().GetResult();

                var countryOp = mainSearchFilters.GetFilterOperator("CountryOp");
                var country = mainSearchFilters.FirstOrDefault(f => f.Property == "Country");
                if (country != null)
                {
                    country.Operator = countryOp;
                    var countries = country.GetValueList();

                    if (countries.Count > 0)
                    {
                        if (country.Operator == "eq")
                            applications = applications.Where(m => countries.Contains(m.Country));
                        else
                            applications = applications.Where(m => !countries.Contains(m.Country));

                        mainSearchFilters.Remove(country);
                    }
                }

                var caseTypeOp = mainSearchFilters.GetFilterOperator("CaseTypeOp");
                var caseType = mainSearchFilters.FirstOrDefault(f => f.Property == "CaseType");
                if (caseType != null)
                {
                    caseType.Operator = caseTypeOp;
                    var caseTypes = caseType.GetValueList();

                    if (caseTypes.Count > 0)
                    {
                        if (caseType.Operator == "eq")
                            applications = applications.Where(m => caseTypes.Contains(m.CaseType));
                        else
                            applications = applications.Where(m => !caseTypes.Contains(m.CaseType));

                        mainSearchFilters.Remove(caseType);
                    }
                }

                var applicationStatusOp = mainSearchFilters.GetFilterOperator("ApplicationStatusOp");
                var applicationStatus = mainSearchFilters.FirstOrDefault(f => f.Property == "ApplicationStatus");
                if (applicationStatus != null)
                {
                    applicationStatus.Operator = applicationStatusOp;
                    var statuses = applicationStatus.GetValueList();

                    if (statuses.Count > 0)
                    {
                        if (applicationStatus.Operator == "eq")
                            applications = applications.Where(m => statuses.Contains(m.ApplicationStatus));
                        else
                            applications = applications.Where(m => !statuses.Contains(m.ApplicationStatus));

                        mainSearchFilters.Remove(applicationStatus);
                    }
                }

                var area = mainSearchFilters.FirstOrDefault(f => f.Property == "Area");
                if (area != null)
                {
                    applications = applications.Where(a => a.PatCountry.PatCountryAreas.Any(ca => ca.Area.Area == area.Value));
                    mainSearchFilters.Remove(area);
                }

                var indicatorOp = mainSearchFilters.GetFilterOperator("IndicatorOp");
                if (mainSearchFilters.FirstOrDefault(f => f.Property.StartsWith("DueDate.")) != null)
                {
                    Expression<Func<PatDueDate, bool>> dueDatePredicate = (item) => false;
                    Expression<Func<PatDueDate, bool>> dueDateDummyPredicate = (item) => false;

                    var actionDue = mainSearchFilters.FirstOrDefault(f => f.Property == "DueDate.ActionDue");
                    if (actionDue != null)
                    {
                        var actionDues = actionDue.GetValueListForLoop();
                        if (actionDues.Count > 0)
                        {
                            var actionDuePredicate = R10.Web.Helpers.ExpressionHelper.BuildLoopNestedPredicate<PatDueDate>("ActionDue", actionDues, false);
                            if (dueDatePredicate.ToString() == dueDateDummyPredicate.ToString())
                                dueDatePredicate = dueDatePredicate.Or(actionDuePredicate);
                            else
                                dueDatePredicate = dueDatePredicate.And(actionDuePredicate);
                        }
                    }

                    var indicator = mainSearchFilters.FirstOrDefault(f => f.Property == "DueDate.Indicator");
                    if (indicator != null)
                    {
                        indicator.Operator = indicatorOp;
                        var indicators = indicator.GetValueListForLoop();
                        if (indicators.Count > 0)
                        {
                            Expression<Func<PatDueDate, bool>> indicatorPredicate = dd => ((indicator.Operator == "eq" && indicators.Contains(dd.Indicator))
                                                                                                || (indicator.Operator != "eq" && !indicators.Contains(dd.Indicator)));
                            if (dueDatePredicate.ToString() == dueDateDummyPredicate.ToString())
                                dueDatePredicate = dueDatePredicate.Or(indicatorPredicate);
                            else
                                dueDatePredicate = dueDatePredicate.And(indicatorPredicate);
                        }
                    }

                    var dueDateFrom = mainSearchFilters.FirstOrDefault(f => f.Property == "DueDate.DueDateFrom");
                    var dueDateTo = mainSearchFilters.FirstOrDefault(f => f.Property == "DueDate.DueDateTo");
                    var dateTakenFrom = mainSearchFilters.FirstOrDefault(f => f.Property == "DueDate.DateTakenFrom");
                    var dateTakenTo = mainSearchFilters.FirstOrDefault(f => f.Property == "DueDate.DateTakenTo");
                    var outstandingOnly = mainSearchFilters.FirstOrDefault(f => f.Property == "DueDate.ShowOutstandingActionsOnly");

                    Expression<Func<PatDueDate, bool>> dueDateCombinedPredicate = d => (
                                                                    (dueDateFrom == null || d.DueDate >= Convert.ToDateTime(dueDateFrom.Value)) &&
                                                                    (dueDateTo == null || d.DueDate <= Convert.ToDateTime(dueDateTo.Value)) &&
                                                                    (dateTakenFrom == null || d.DateTaken >= Convert.ToDateTime(dateTakenFrom.Value)) &&
                                                                    (dateTakenTo == null || d.DateTaken <= Convert.ToDateTime(dateTakenTo.Value)) &&
                                                                    (outstandingOnly == null || d.DateTaken == null)
                                                                );

                    if (dueDatePredicate.ToString() == dueDateDummyPredicate.ToString())
                        dueDatePredicate = dueDatePredicate.Or(dueDateCombinedPredicate);
                    else
                        dueDatePredicate = dueDatePredicate.And(dueDateCombinedPredicate);


                    var ddAnyPredicate = R10.Core.ExpressionHelper.BuildAnyPredicate<PatActionDue>("DueDates", dueDatePredicate);
                    var actionAnyPredicate = R10.Core.ExpressionHelper.BuildAnyPredicate<CountryApplication>("ActionDues", ddAnyPredicate);

                    applications = applications.Where(actionAnyPredicate);

                    //applications = applications.Where(a => a.ActionDues.Any(ad => ad.DueDates.Any(d => (actionDue == null || EF.Functions.Like(d.ActionDue, actionDue.Value)) &&
                    //                                                                                   (indicator == null || EF.Functions.Like(d.Indicator, indicator.Value)) &&
                    //                                                                                   (dueDateFrom == null || d.DueDate >= Convert.ToDateTime(dueDateFrom.Value)) &&
                    //                                                                                   (dueDateTo == null || d.DueDate <= Convert.ToDateTime(dueDateTo.Value)) &&
                    //                                                                                   (dateTakenFrom == null || d.DateTaken >= Convert.ToDateTime(dateTakenFrom.Value)) &&
                    //                                                                                   (dateTakenTo == null || d.DateTaken <= Convert.ToDateTime(dateTakenTo.Value)) &&
                    //                                                                                   (outstandingOnly == null || d.DateTaken == null))));

                    mainSearchFilters.Remove(actionDue);
                    mainSearchFilters.Remove(indicator);
                    mainSearchFilters.Remove(dueDateFrom);
                    mainSearchFilters.Remove(dueDateTo);
                    mainSearchFilters.Remove(dateTakenFrom);
                    mainSearchFilters.Remove(dateTakenTo);
                    mainSearchFilters.Remove(outstandingOnly);
                }

                if (mainSearchFilters.FirstOrDefault(f => f.Property.StartsWith("AssignmentsHistory.")) != null)
                {
                    Expression<Func<PatAssignmentHistory, bool>> assignmentPredicate = (item) => false;
                    Expression<Func<PatAssignmentHistory, bool>> assignmentDummyPredicate = (item) => false;

                    var assignFrom = mainSearchFilters.FirstOrDefault(f => f.Property == "AssignmentsHistory.AssignmentFrom");
                    if (assignFrom != null)
                    {
                        var assignFroms = assignFrom.GetValueListForLoop();
                        if (assignFroms.Count > 0)
                        {
                            var assignFromPredicate = R10.Web.Helpers.ExpressionHelper.BuildLoopNestedPredicate<PatAssignmentHistory>("AssignmentFrom", assignFroms, false);
                            if (assignmentPredicate.ToString() == assignmentDummyPredicate.ToString())
                                assignmentPredicate = assignmentPredicate.Or(assignFromPredicate);
                            else
                                assignmentPredicate = assignmentPredicate.And(assignFromPredicate);
                        }
                    }

                    var assignTo = mainSearchFilters.FirstOrDefault(f => f.Property == "AssignmentsHistory.AssignmentTo");
                    if (assignTo != null)
                    {
                        var assignTos = assignTo.GetValueListForLoop();
                        if (assignTos.Count > 0)
                        {
                            var assignToPredicate = R10.Web.Helpers.ExpressionHelper.BuildLoopNestedPredicate<PatAssignmentHistory>("AssignmentTo", assignTos, false);
                            if (assignmentPredicate.ToString() == assignmentDummyPredicate.ToString())
                                assignmentPredicate = assignmentPredicate.Or(assignToPredicate);
                            else
                                assignmentPredicate = assignmentPredicate.And(assignToPredicate);
                        }
                    }

                    var assignDateFrom = mainSearchFilters.FirstOrDefault(f => f.Property == "AssignmentsHistory.AssignmentDateFrom");
                    var assignDateTo = mainSearchFilters.FirstOrDefault(f => f.Property == "AssignmentsHistory.AssignmentDateTo");
                    var assignStatus = mainSearchFilters.FirstOrDefault(f => f.Property == "AssignmentsHistory.AssignmentStatus");
                    var reel = mainSearchFilters.FirstOrDefault(f => f.Property == "AssignmentsHistory.Reel");
                    var frame = mainSearchFilters.FirstOrDefault(f => f.Property == "AssignmentsHistory.Frame");

                    Expression<Func<PatAssignmentHistory, bool>> assignCombinedPredicate = a => (
                                                        (assignDateFrom == null || a.AssignmentDate >= Convert.ToDateTime(assignDateFrom.Value)) &&
                                                        (assignDateTo == null || a.AssignmentDate <= Convert.ToDateTime(assignDateTo.Value).AddDays(1).AddSeconds(-1)) &&
                                                        (assignStatus == null || EF.Functions.Like(a.AssignmentStatus, assignStatus.Value)) &&
                                                        (reel == null || EF.Functions.Like(a.Reel, reel.Value)) &&
                                                        (frame == null || EF.Functions.Like(a.Frame, frame.Value))
                                                    );

                    if (assignmentPredicate.ToString() == assignmentDummyPredicate.ToString())
                        assignmentPredicate = assignmentPredicate.Or(assignCombinedPredicate);
                    else
                        assignmentPredicate = assignmentPredicate.And(assignCombinedPredicate);

                    var assignmentAnyPredicate = R10.Core.ExpressionHelper.BuildAnyPredicate<CountryApplication>("AssignmentsHistory", assignmentPredicate);
                    applications = applications.Where(assignmentAnyPredicate);

                    //applications = applications.Where(ca => ca.AssignmentsHistory
                    //                    .Any(a => (assignFrom == null || EF.Functions.Like(a.AssignmentFrom, assignFrom.Value)) &&
                    //                                (assignTo == null || EF.Functions.Like(a.AssignmentTo, assignTo.Value)) &&
                    //                                (assignDateFrom == null || a.AssignmentDate >= Convert.ToDateTime(assignDateFrom.Value)) &&
                    //                                (assignDateTo == null || a.AssignmentDate <= Convert.ToDateTime(assignDateTo.Value).AddDays(1).AddSeconds(-1)) &&
                    //                                (assignStatus == null || EF.Functions.Like(a.AssignmentStatus, assignStatus.Value)) &&
                    //                                (reel == null || EF.Functions.Like(a.Reel, reel.Value)) &&
                    //                                (frame == null || EF.Functions.Like(a.Frame, frame.Value))));

                    mainSearchFilters.Remove(assignFrom);
                    mainSearchFilters.Remove(assignTo);
                    mainSearchFilters.Remove(assignDateFrom);
                    mainSearchFilters.Remove(assignDateTo);
                    mainSearchFilters.Remove(assignStatus);
                    mainSearchFilters.Remove(reel);
                    mainSearchFilters.Remove(frame);
                }

                if (mainSearchFilters.FirstOrDefault(f => f.Property.StartsWith("Licensees.")) != null)
                {
                    Expression<Func<PatLicensee, bool>> licanseePredicate = (item) => false;
                    Expression<Func<PatLicensee, bool>> licanseeDummyPredicate = (item) => false;
                    var licensor = mainSearchFilters.FirstOrDefault(f => f.Property == "Licensees.Licensor");
                    if (licensor != null)
                    {
                        var licensors = licensor.GetValueListForLoop();
                        if (licensors.Count > 0)
                        {
                            var licensorPredicate = R10.Web.Helpers.ExpressionHelper.BuildLoopNestedPredicate<PatLicensee>("Licensor", licensors, false);
                            if (licanseePredicate.ToString() == licanseeDummyPredicate.ToString())
                                licanseePredicate = licanseePredicate.Or(licensorPredicate);
                            else
                                licanseePredicate = licanseePredicate.And(licensorPredicate);
                        }
                    }

                    var licensee = mainSearchFilters.FirstOrDefault(f => f.Property == "Licensees.Licensee");
                    if (licensee != null)
                    {
                        var licensees = licensee.GetValueListForLoop();
                        if (licensees.Count > 0)
                        {
                            var licenseePredicate = R10.Web.Helpers.ExpressionHelper.BuildLoopNestedPredicate<PatLicensee>("Licensee", licensees, false);
                            if (licanseePredicate.ToString() == licanseeDummyPredicate.ToString())
                                licanseePredicate = licanseePredicate.Or(licenseePredicate);
                            else
                                licanseePredicate = licanseePredicate.And(licenseePredicate);
                        }
                    }

                    var licenseNo = mainSearchFilters.FirstOrDefault(f => f.Property == "Licensees.LicenseNo");
                    var licenseType = mainSearchFilters.FirstOrDefault(f => f.Property == "Licensees.LicenseType");
                    var licenseStartFrom = mainSearchFilters.FirstOrDefault(f => f.Property == "Licensees.LicenseStartFrom");
                    var licenseStartTo = mainSearchFilters.FirstOrDefault(f => f.Property == "Licensees.LicenseStartTo");
                    var licenseExpireFrom = mainSearchFilters.FirstOrDefault(f => f.Property == "Licensees.LicenseExpireFrom");
                    var licenseExpireTo = mainSearchFilters.FirstOrDefault(f => f.Property == "Licensees.LicenseExpireTo");

                    Expression<Func<PatLicensee, bool>> licenseeCombinedPredicate = l => (
                                                        (licenseNo == null || EF.Functions.Like(l.LicenseNo, licenseNo.Value)) &&
                                                        (licenseType == null || EF.Functions.Like(l.LicenseType, licenseType.Value)) &&
                                                        (licenseStartFrom == null || l.LicenseStart >= Convert.ToDateTime(licenseStartFrom.Value)) &&
                                                        (licenseStartTo == null || l.LicenseStart <= Convert.ToDateTime(licenseStartTo.Value)) &&
                                                        (licenseExpireFrom == null || l.LicenseExpire >= Convert.ToDateTime(licenseExpireFrom.Value)) &&
                                                        (licenseExpireTo == null || l.LicenseExpire <= Convert.ToDateTime(licenseExpireTo.Value))
                                                    );

                    if (licanseePredicate.ToString() == licanseeDummyPredicate.ToString())
                        licanseePredicate = licanseePredicate.Or(licenseeCombinedPredicate);
                    else
                        licanseePredicate = licanseePredicate.And(licenseeCombinedPredicate);

                    var licenseeAnyPredicate = R10.Core.ExpressionHelper.BuildAnyPredicate<CountryApplication>("Licensees", licanseePredicate);
                    applications = applications.Where(licenseeAnyPredicate);

                    mainSearchFilters.Remove(licensor);
                    mainSearchFilters.Remove(licensee);
                    mainSearchFilters.Remove(licenseNo);
                    mainSearchFilters.Remove(licenseType);
                    mainSearchFilters.Remove(licenseStartFrom);
                    mainSearchFilters.Remove(licenseStartTo);
                    mainSearchFilters.Remove(licenseExpireFrom);
                    mainSearchFilters.Remove(licenseExpireTo);
                }

                var costTypeOp = mainSearchFilters.GetFilterOperator("CostTypeOp");
                if (mainSearchFilters.FirstOrDefault(f => f.Property.StartsWith("CostTrackings.")) != null)
                {
                    Expression<Func<PatCostTrack, bool>> costTrackPredicate = (item) => false;
                    Expression<Func<PatCostTrack, bool>> costTrackDummyPredicate = (item) => false;

                    var costType = mainSearchFilters.FirstOrDefault(f => f.Property == "CostTrackings.CostType");
                    if (costType != null)
                    {
                        costType.Operator = costTypeOp;
                        var costTypes = costType.GetValueListForLoop();
                        if (costTypes.Count > 0)
                        {
                            Expression<Func<PatCostTrack, bool>> predicate = (item) => false;
                            if (costType.Operator == "eq")
                            {
                                foreach (var val in costTypes)
                                {
                                    predicate = predicate.Or(ct => EF.Functions.Like(ct.CostType, val));
                                }
                            }
                            else
                            {
                                foreach (var val in costTypes)
                                {
                                    predicate = predicate.Or(ct => !EF.Functions.Like(ct.CostType, val));
                                }
                            }

                            if (costTrackPredicate.ToString() == costTrackDummyPredicate.ToString())
                                costTrackPredicate = costTrackPredicate.Or(predicate);
                            else
                                costTrackPredicate = costTrackPredicate.And(predicate);
                        }
                    }

                    var invoiceNumber = mainSearchFilters.FirstOrDefault(f => f.Property == "CostTrackings.InvoiceNumber");
                    var invoiceDateFrom = mainSearchFilters.FirstOrDefault(f => f.Property == "CostTrackings.InvoiceDateFrom");
                    var invoiceDateTo = mainSearchFilters.FirstOrDefault(f => f.Property == "CostTrackings.InvoiceDateTo");
                    var paymentDateFrom = mainSearchFilters.FirstOrDefault(f => f.Property == "CostTrackings.PayDateFrom");
                    var paymentDateTo = mainSearchFilters.FirstOrDefault(f => f.Property == "CostTrackings.PayDateTo");

                    Expression<Func<PatCostTrack, bool>> costTrackCombinedPredicate = c => (
                                                    (invoiceNumber == null || EF.Functions.Like(c.InvoiceNumber, invoiceNumber.Value)) &&
                                                    (invoiceDateFrom == null || c.InvoiceDate >= Convert.ToDateTime(invoiceDateFrom.Value)) &&
                                                    (invoiceDateTo == null || c.InvoiceDate <= Convert.ToDateTime(invoiceDateTo.Value)) &&
                                                    (paymentDateFrom == null || c.PayDate >= Convert.ToDateTime(paymentDateFrom.Value)) &&
                                                    (paymentDateTo == null || c.PayDate <= Convert.ToDateTime(paymentDateTo.Value))
                                                );

                    if (costTrackPredicate.ToString() == costTrackDummyPredicate.ToString())
                        costTrackPredicate = costTrackPredicate.Or(costTrackCombinedPredicate);
                    else
                        costTrackPredicate = costTrackPredicate.And(costTrackCombinedPredicate);

                    var costTrackAnyPredicate = R10.Core.ExpressionHelper.BuildAnyPredicate<CountryApplication>("CostTrackings", costTrackPredicate);
                    applications = applications.Where(costTrackAnyPredicate);

                    //applications = applications.Where(a => a.CostTrackings
                    //                    .Any(c => (costType == null || EF.Functions.Like(c.CostType, costType.Value)) &&
                    //                                (invoiceNumber == null || EF.Functions.Like(c.InvoiceNumber, invoiceNumber.Value)) &&
                    //                                (invoiceDateFrom == null || c.InvoiceDate >= Convert.ToDateTime(invoiceDateFrom.Value)) &&
                    //                                (invoiceDateTo == null || c.InvoiceDate <= Convert.ToDateTime(invoiceDateTo.Value)) &&
                    //                                (paymentDateFrom == null || c.PayDate >= Convert.ToDateTime(paymentDateFrom.Value)) &&
                    //                                (paymentDateTo == null || c.PayDate <= Convert.ToDateTime(paymentDateTo.Value))));

                    mainSearchFilters.Remove(costType);
                    mainSearchFilters.Remove(invoiceNumber);
                    mainSearchFilters.Remove(invoiceDateFrom);
                    mainSearchFilters.Remove(invoiceDateTo);
                    mainSearchFilters.Remove(paymentDateFrom);
                    mainSearchFilters.Remove(paymentDateTo);
                }

                if (mainSearchFilters.FirstOrDefault(f => f.Property.StartsWith("Client.")) != null)
                {
                    Expression<Func<CountryApplication, bool>> appPredicate = (item) => false;
                    Expression<Func<CountryApplication, bool>> appDummyPredicate = (item) => false;
                    var clientCode = mainSearchFilters.FirstOrDefault(f => f.Property == "Client.ClientCode");
                    if (clientCode != null)
                    {
                        var clientCodes = clientCode.GetValueListForLoop();
                        if (clientCodes.Count > 0)
                        {
                            Expression<Func<CountryApplication, bool>> clienCodePredicate = (item) => false;
                            foreach (var val in clientCodes)
                            {
                                clienCodePredicate = clienCodePredicate.Or(app => EF.Functions.Like(app.Invention.Client.ClientCode, val));
                            }

                            if (appPredicate.ToString() == appDummyPredicate.ToString())
                                appPredicate = appPredicate.Or(clienCodePredicate);
                            else
                                appPredicate = appPredicate.And(clienCodePredicate);
                        }
                    }

                    var clientName = mainSearchFilters.FirstOrDefault(f => f.Property == "Client.ClientName");
                    if (clientName != null)
                    {
                        var clientNames = clientName.GetValueListForLoop();
                        if (clientNames.Count > 0)
                        {
                            Expression<Func<CountryApplication, bool>> clienNamePredicate = (item) => false;
                            foreach (var val in clientNames)
                            {
                                clienNamePredicate = clienNamePredicate.Or(app => EF.Functions.Like(app.Invention.Client.ClientName, val));
                            }

                            if (appPredicate.ToString() == appDummyPredicate.ToString())
                                appPredicate = appPredicate.Or(clienNamePredicate);
                            else
                                appPredicate = appPredicate.And(clienNamePredicate);
                        }
                    }

                    applications = applications.Where(appPredicate);

                    //applications = applications.Where(a =>
                    //    (clientCode == null || EF.Functions.Like(a.Invention.Client.ClientCode, clientCode.Value)) &&
                    //    (clientName == null || EF.Functions.Like(a.Invention.Client.ClientName, clientName.Value))
                    //);

                    mainSearchFilters.Remove(clientCode);
                    mainSearchFilters.Remove(clientName);
                }

                if (mainSearchFilters.FirstOrDefault(f => f.Property.StartsWith("Agent.")) != null)
                {
                    var agentCode = mainSearchFilters.FirstOrDefault(f => f.Property == "Agent.AgentCode");
                    var agentName = mainSearchFilters.FirstOrDefault(f => f.Property == "Agent.AgentName");

                    if (agentCode != null)
                    {
                        var agentCodes = agentCode.GetValueListForLoop();
                        if (agentCodes.Count > 0)
                        {
                            Expression<Func<CountryApplication, bool>> agentCodePredicate = (item) => false;
                            foreach (var val in agentCodes)
                            {
                                agentCodePredicate = agentCodePredicate.Or(app => EF.Functions.Like(app.Agent.AgentCode, val));
                            }
                            applications = applications.Where(agentCodePredicate);
                        }
                    }
                    if (agentName != null)
                    {
                        var agentNames = agentName.GetValueListForLoop();
                        if (agentNames.Count > 0)
                        {
                            Expression<Func<CountryApplication, bool>> agentNamePredicate = (item) => false;
                            foreach (var val in agentNames)
                            {
                                agentNamePredicate = agentNamePredicate.Or(app => EF.Functions.Like(app.Agent.AgentName, val));
                            }
                            applications = applications.Where(agentNamePredicate);
                        }
                    }

                    //applications = applications.Where(a => (agentCode == null || EF.Functions.Like(a.Agent.AgentCode, agentCode.Value)) &&
                    //                                       (agentName == null || EF.Functions.Like(a.Agent.AgentName, agentName.Value)));
                    mainSearchFilters.Remove(agentCode);
                    mainSearchFilters.Remove(agentName);
                }

                if (mainSearchFilters.FirstOrDefault(f => f.Property.StartsWith("TaxAgent.")) != null)
                {
                    var agentCode = mainSearchFilters.FirstOrDefault(f => f.Property == "TaxAgent.AgentCode");
                    var agentName = mainSearchFilters.FirstOrDefault(f => f.Property == "TaxAgent.AgentName");

                    if (agentCode != null)
                    {
                        var agentCodes = agentCode.GetValueListForLoop();
                        if (agentCodes.Count > 0)
                        {
                            Expression<Func<CountryApplication, bool>> agentCodePredicate = (item) => false;
                            foreach (var val in agentCodes)
                            {
                                agentCodePredicate = agentCodePredicate.Or(app => EF.Functions.Like(app.TaxAgent.AgentCode, val));
                            }
                            applications = applications.Where(agentCodePredicate);
                        }
                    }
                    if (agentName != null)
                    {
                        var agentNames = agentName.GetValueListForLoop();
                        if (agentNames.Count > 0)
                        {
                            Expression<Func<CountryApplication, bool>> agentNamePredicate = (item) => false;
                            foreach (var val in agentNames)
                            {
                                agentNamePredicate = agentNamePredicate.Or(app => EF.Functions.Like(app.TaxAgent.AgentName, val));
                            }
                            applications = applications.Where(agentNamePredicate);
                        }
                    }

                    mainSearchFilters.Remove(agentCode);
                    mainSearchFilters.Remove(agentName);
                }

                if (mainSearchFilters.FirstOrDefault(f => f.Property.StartsWith("LegalRepresentative.")) != null)
                {
                    var agentCode = mainSearchFilters.FirstOrDefault(f => f.Property == "LegalRepresentative.AgentCode");
                    var agentName = mainSearchFilters.FirstOrDefault(f => f.Property == "LegalRepresentative.AgentName");

                    if (agentCode != null)
                    {
                        var agentCodes = agentCode.GetValueListForLoop();
                        if (agentCodes.Count > 0)
                        {
                            Expression<Func<CountryApplication, bool>> agentCodePredicate = (item) => false;
                            foreach (var val in agentCodes)
                            {
                                agentCodePredicate = agentCodePredicate.Or(app => EF.Functions.Like(app.LegalRepresentative.AgentCode, val));
                            }
                            applications = applications.Where(agentCodePredicate);
                        }
                    }
                    if (agentName != null)
                    {
                        var agentNames = agentName.GetValueListForLoop();
                        if (agentNames.Count > 0)
                        {
                            Expression<Func<CountryApplication, bool>> agentNamePredicate = (item) => false;
                            foreach (var val in agentNames)
                            {
                                agentNamePredicate = agentNamePredicate.Or(app => EF.Functions.Like(app.LegalRepresentative.AgentName, val));
                            }
                            applications = applications.Where(agentNamePredicate);
                        }
                    }

                    mainSearchFilters.Remove(agentCode);
                    mainSearchFilters.Remove(agentName);
                }


                if (mainSearchFilters.FirstOrDefault(f => f.Property.StartsWith("Owner.")) != null)
                {
                    Expression<Func<PatOwnerApp, bool>> ownerPredicate = (item) => false;
                    Expression<Func<PatOwnerApp, bool>> ownerDummyPredicate = (item) => false;
                    var ownerCode = mainSearchFilters.FirstOrDefault(f => f.Property == "Owner.OwnerCode");
                    if (ownerCode != null)
                    {
                        var ownerCodes = ownerCode.GetValueListForLoop();
                        if (ownerCodes.Count > 0)
                        {
                            var ownerCodePredicate = R10.Web.Helpers.ExpressionHelper.BuildLoopNestedPredicate<PatOwnerApp>("Owner.OwnerCode", ownerCodes, false);
                            if (ownerPredicate.ToString() == ownerDummyPredicate.ToString())
                                ownerPredicate = ownerPredicate.Or(ownerCodePredicate);
                            else
                                ownerPredicate = ownerPredicate.And(ownerCodePredicate);
                        }
                    }
                    var ownerName = mainSearchFilters.FirstOrDefault(f => f.Property == "Owner.OwnerName");
                    if (ownerName != null)
                    {
                        var ownerNames = ownerName.GetValueListForLoop();
                        if (ownerNames.Count > 0)
                        {
                            var ownerNamePredicate = R10.Web.Helpers.ExpressionHelper.BuildLoopNestedPredicate<PatOwnerApp>("Owner.OwnerName", ownerNames, false);
                            if (ownerPredicate.ToString() == ownerDummyPredicate.ToString())
                                ownerPredicate = ownerPredicate.Or(ownerNamePredicate);
                            else
                                ownerPredicate = ownerPredicate.And(ownerNamePredicate);
                        }
                    }
                    var appAnyPredicate = R10.Core.ExpressionHelper.BuildAnyPredicate<CountryApplication>("Owners", ownerPredicate);
                    applications = applications.Where(appAnyPredicate);

                    //applications = applications.Where(a => (ownerCode == null || a.Owners.Any(ao => EF.Functions.Like(ao.Owner.OwnerCode, ownerCode.Value))) &&
                    //                                       (ownerName == null || a.Owners.Any(ao => EF.Functions.Like(ao.Owner.OwnerName, ownerName.Value))));
                    mainSearchFilters.Remove(ownerCode);
                    mainSearchFilters.Remove(ownerName);
                }

                if (mainSearchFilters.FirstOrDefault(f => f.Property.StartsWith("Product.")) != null)
                {
                    Expression<Func<PatProduct, bool>> productPredicate = (item) => false;
                    Expression<Func<PatProduct, bool>> productDummyPredicate = (item) => false;
                    var productName = mainSearchFilters.FirstOrDefault(f => f.Property == "Product.ProductName");
                    if (productName != null)
                    {
                        var productNames = productName.GetValueListForLoop();
                        if (productNames.Count > 0)
                        {
                            var productNamePredicate = R10.Web.Helpers.ExpressionHelper.BuildLoopNestedPredicate<PatProduct>("Product.ProductName", productNames, false);
                            if (productPredicate.ToString() == productDummyPredicate.ToString())
                                productPredicate = productPredicate.Or(productNamePredicate);
                            else
                                productPredicate = productPredicate.And(productNamePredicate);
                        }
                    }
                    var productCategory = mainSearchFilters.FirstOrDefault(f => f.Property == "Product.ProductCategory");
                    if (productCategory != null)
                    {
                        var productCategories = productCategory.GetValueListForLoop();
                        if (productCategories.Count > 0)
                        {
                            var productCategoryPredicate = R10.Web.Helpers.ExpressionHelper.BuildLoopNestedPredicate<PatProduct>("Product.ProductCategory", productCategories, false);
                            if (productPredicate.ToString() == productDummyPredicate.ToString())
                                productPredicate = productPredicate.Or(productCategoryPredicate);
                            else
                                productPredicate = productPredicate.And(productCategoryPredicate);
                        }
                    }

                    var appAnyPredicate = R10.Core.ExpressionHelper.BuildAnyPredicate<CountryApplication>("Products", productPredicate);
                    applications = applications.Where(appAnyPredicate);

                    //applications = applications.Where(a => (productName == null || a.Products.Any(ap => EF.Functions.Like(ap.Product.ProductName, productName.Value))) &&
                    //                                        (productCategory == null || a.Products.Any(ap => EF.Functions.Like(ap.Product.ProductCategory, productCategory.Value))));

                    mainSearchFilters.Remove(productName);
                    mainSearchFilters.Remove(productCategory);
                }

                if (mainSearchFilters.FirstOrDefault(f => f.Property.StartsWith("PatentScore.")) != null)
                {
                    var patScoreRemarks = mainSearchFilters.FirstOrDefault(f => f.Property == "PatentScore.Remarks");
                    var patScoreFrom = mainSearchFilters.FirstOrDefault(f => f.Property == "PatentScore.ScoreFrom");
                    var patScoreTo = mainSearchFilters.FirstOrDefault(f => f.Property == "PatentScore.ScoreTo");

                    if (patScoreRemarks != null)
                    {
                        applications = applications.Where(a => a.PatScores.Any(ap => EF.Functions.Like(ap.Remarks, patScoreRemarks.Value)));
                        mainSearchFilters.Remove(patScoreRemarks);
                    }

                    if (patScoreFrom != null || patScoreTo != null)
                    {
                        applications = applications.Where(a => _repository.PatAverageScoreDTO.Any(av => av.AppId == a.AppId &&
                          (
                            (patScoreFrom == null || av.AverageScore >= Convert.ToDouble(patScoreFrom.Value)) &&
                            (patScoreTo == null || av.AverageScore <= Convert.ToDouble(patScoreTo.Value))
                          )
                        ));
                        mainSearchFilters.Remove(patScoreFrom);
                        mainSearchFilters.Remove(patScoreTo);
                    }

                }

                if (mainSearchFilters.FirstOrDefault(f => f.Property.StartsWith("Attorney.")) != null)
                {
                    Expression<Func<CountryApplication, bool>> appPredicate = (item) => false;
                    Expression<Func<CountryApplication, bool>> appDummyPredicate = (item) => false;
                    var attorneyCode = mainSearchFilters.FirstOrDefault(f => f.Property == "Attorney.AttorneyCode");
                    if (attorneyCode != null)
                    {
                        var attorneyCodes = attorneyCode.GetValueListForLoop();
                        if (attorneyCodes.Count > 0)
                        {
                            Expression<Func<CountryApplication, bool>> attorneyCodePredicate = (item) => false;
                            foreach (var val in attorneyCodes)
                            {
                                attorneyCodePredicate = attorneyCodePredicate.Or(a => EF.Functions.Like(a.Invention.Attorney1.AttorneyCode, val) ||
                                                                                      EF.Functions.Like(a.Invention.Attorney2.AttorneyCode, val) ||
                                                                                      EF.Functions.Like(a.Invention.Attorney3.AttorneyCode, val) ||
                                                                                      EF.Functions.Like(a.Invention.Attorney4.AttorneyCode, val) ||
                                                                                      EF.Functions.Like(a.Invention.Attorney5.AttorneyCode, val));
                            }

                            if (appPredicate.ToString() == appDummyPredicate.ToString())
                                appPredicate = appPredicate.Or(attorneyCodePredicate);
                            else
                                appPredicate = appPredicate.And(attorneyCodePredicate);
                        }
                    }

                    var attorneyName = mainSearchFilters.FirstOrDefault(f => f.Property == "Attorney.AttorneyName");
                    if (attorneyName != null)
                    {
                        var attorneyNames = attorneyName.GetValueListForLoop();
                        if (attorneyNames.Count > 0)
                        {
                            Expression<Func<CountryApplication, bool>> attorneyNamePredicate = (item) => false;
                            foreach (var val in attorneyNames)
                            {
                                attorneyNamePredicate = attorneyNamePredicate.Or(a => EF.Functions.Like(a.Invention.Attorney1.AttorneyName, val) ||
                                                                                    EF.Functions.Like(a.Invention.Attorney2.AttorneyName, val) ||
                                                                                    EF.Functions.Like(a.Invention.Attorney3.AttorneyName, val) ||
                                                                                    EF.Functions.Like(a.Invention.Attorney4.AttorneyName, val) ||
                                                                                    EF.Functions.Like(a.Invention.Attorney5.AttorneyName, val));
                            }

                            if (appPredicate.ToString() == appDummyPredicate.ToString())
                                appPredicate = appPredicate.Or(attorneyNamePredicate);
                            else
                                appPredicate = appPredicate.And(attorneyNamePredicate);
                        }
                    }

                    applications = applications.Where(appPredicate);

                    //Expression<Func<CountryApplication, bool>> attorneyFilter = a =>
                    //   (attorneyCode == null || EF.Functions.Like(a.Invention.Attorney1.AttorneyCode, attorneyCode.Value) ||
                    //                          EF.Functions.Like(a.Invention.Attorney2.AttorneyCode, attorneyCode.Value) ||
                    //                          EF.Functions.Like(a.Invention.Attorney3.AttorneyCode, attorneyCode.Value) ||
                    //                          EF.Functions.Like(a.Invention.Attorney4.AttorneyCode, attorneyCode.Value) ||
                    //                          EF.Functions.Like(a.Invention.Attorney5.AttorneyCode, attorneyCode.Value)) &&

                    //   (attorneyName == null || EF.Functions.Like(a.Invention.Attorney1.AttorneyName, attorneyName.Value) ||
                    //                            EF.Functions.Like(a.Invention.Attorney2.AttorneyName, attorneyName.Value) ||
                    //                            EF.Functions.Like(a.Invention.Attorney3.AttorneyName, attorneyName.Value) ||
                    //                            EF.Functions.Like(a.Invention.Attorney4.AttorneyName, attorneyName.Value) ||
                    //                            EF.Functions.Like(a.Invention.Attorney5.AttorneyName, attorneyName.Value));

                    //applications = applications.Where(attorneyFilter);

                    mainSearchFilters.Remove(attorneyCode);
                    mainSearchFilters.Remove(attorneyName);
                }

                var inventor = mainSearchFilters.FirstOrDefault(f => f.Property == "AppInventor");
                if (inventor != null)
                {
                    var inventors = inventor.GetValueListForLoop();
                    if (inventors.Count > 0)
                    {
                        Expression<Func<PatInventorApp, bool>> predicate = (item) => false;
                        foreach (var invt in inventors)
                        {
                            predicate = predicate.Or(a => EF.Functions.Like(a.InventorAppInventor.Inventor, invt));
                        }
                        var appAnyPredicate = R10.Core.ExpressionHelper.BuildAnyPredicate<CountryApplication>("Inventors", predicate);
                        applications = applications.Where(appAnyPredicate);
                    }
                    //applications = applications.Where(a => a.Inventors.Any(i => EF.Functions.Like(i.InventorAppInventor.Inventor, inventor.Value)));
                    mainSearchFilters.Remove(inventor);
                }

                var parentCase = mainSearchFilters.FirstOrDefault(f => f.Property == "ParentCase");
                if (parentCase != null)
                {
                    applications = applications.Where(a => _applicationService.ParentApplications.Any(p => EF.Functions.Like(p.ParentCase, parentCase.Value) && p.ParentId == a.ParentAppId));
                    mainSearchFilters.Remove(parentCase);
                }

                var parentCaseTD = mainSearchFilters.FirstOrDefault(f => f.Property == "ParentCaseTD");
                if (parentCaseTD != null)
                {
                    applications = applications.Where(a => _applicationService.TerminalDisclaimerParents.Any(p => EF.Functions.Like(p.ParentCase, parentCaseTD.Value) && a.PatTerminalDisclaimers.Any(td => p.ParentId == td.TerminalDisclaimerAppId)));
                    mainSearchFilters.Remove(parentCaseTD);
                }

                var rtsDownloaded = mainSearchFilters.FirstOrDefault(f => f.Property == "RTS.Display");
                if (rtsDownloaded != null && !string.IsNullOrEmpty(rtsDownloaded.Value))
                {
                    applications = applications.Where(a => _rtsService.RTSSearchRecords.Any(s =>
                        s.PMSAppId == a.AppId && ((rtsDownloaded.Value == "downloaded" && s.LastWebUpdate != null) || (rtsDownloaded.Value != "downloaded" && s.LastWebUpdate == null))));
                    mainSearchFilters.Remove(rtsDownloaded);
                }

                var rtsAction = mainSearchFilters.FirstOrDefault(f => f.Property == "RTS.Action");
                if (rtsAction != null && !string.IsNullOrEmpty(rtsAction.Value))
                {
                    applications = applications.Where(a => _rtsService.RTSSearchRecords.Any(s =>
                        s.PMSAppId == a.AppId && s.RTSSearchActions.Any(ac => EF.Functions.Like(ac.SearchAction, rtsAction.Value))));
                    mainSearchFilters.Remove(rtsAction);
                }

                var familyNumber = mainSearchFilters.FirstOrDefault(f => f.Property == "FamilyNumber");
                if (familyNumber != null && !string.IsNullOrEmpty(familyNumber.Value))
                {
                    applications = applications.Where(a => EF.Functions.Like(a.Invention.FamilyNumber, familyNumber.Value));
                    mainSearchFilters.Remove(familyNumber);
                }

                if (mainSearchFilters.FirstOrDefault(f => f.Property.StartsWith("Images.")) != null)
                {
                    var docName = mainSearchFilters.FirstOrDefault(f => f.Property == "Images.DocName");
                    var tag = mainSearchFilters.FirstOrDefault(f => f.Property == "Images.Tag");
                    var dateCreatedFrom = mainSearchFilters.FirstOrDefault(f => f.Property == "Images.DateCreatedFrom");
                    var dateCreatedTo = mainSearchFilters.FirstOrDefault(f => f.Property == "Images.DateCreatedTo");
                    var isVerified = mainSearchFilters.FirstOrDefault(f => f.Property == "Images.IsVerified");

                    if (settings.IsSharePointIntegrationOn && settings.IsSharePointListRealTime)
                    {
                        var graphClient = _sharePointService.GetGraphClient();
                        var docs = new List<SharePointGraphDocPicklistViewModel>();

                        if (settings.IsSharePointIntegrationByMetadataOn)
                            docs = graphClient.GetSiteDocumentNamesByMetadata(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.Patent, SharePointDocLibraryFolder.Application, docName != null ? docName.Value : "").GetAwaiter().GetResult();
                        else
                            docs = graphClient.GetSiteDocumentNames(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.Patent, new List<string> { SharePointDocLibraryFolder.Application }, docName != null ? docName.Value : "").GetAwaiter().GetResult();

                        if (dateCreatedFrom != null)
                        {
                            docs = docs.Where(d => d.DateModified >= Convert.ToDateTime(dateCreatedFrom.Value)).ToList();
                        }
                        if (dateCreatedTo != null)
                        {
                            docs = docs.Where(d => d.DateModified <= Convert.ToDateTime(dateCreatedTo.Value)).ToList();
                        }

                        if (docs.Count > 0)
                        {
                            docs.ForEach(d =>
                            {
                                var caseNumber = "";
                                var country = "";
                                var subCase = "";

                                if (settings.IsSharePointIntegrationByMetadataOn)
                                {
                                    var recKeys = d.RecKey.Split(SharePointSeparator.Field);
                                    caseNumber = recKeys[0];
                                    country = recKeys[1];
                                    if (recKeys.Length > 2)
                                    {
                                        subCase = recKeys[2];
                                    }
                                }
                                else
                                {
                                    var folders = d.Folder.Split("/");
                                    caseNumber = folders[1];
                                    var countrySubCase = folders[2].Split(SharePointSeparator.Field);
                                    country = countrySubCase[0];
                                    if (countrySubCase.Length > 1)
                                    {
                                        subCase = countrySubCase[1];
                                    }
                                }
                                var application = _applicationService.CountryApplications.Where(a => a.CaseNumber == caseNumber && a.Country == country && a.SubCase == subCase).FirstOrDefaultAsync().GetAwaiter().GetResult();
                                if (application != null)
                                    d.ParentId = application.AppId;
                            });
                            var recKeys = docs.Select(d => d.ParentId).ToList();
                            applications = applications.Where(a => recKeys.Contains(a.AppId));
                        }
                        else
                        {
                            applications = applications.Where(a => false);
                        }
                    }
                    else
                    {
                        //applications = applications.Where(a =>
                        //  _docService.DocDocuments.Any(d =>
                        //      (d.DocFolder.SystemType == SystemTypeCode.Patent && d.DocFolder.DataKey == "AppId" && d.DocFolder.DataKeyValue == a.AppId) &&
                        //      (docName == null || EF.Functions.Like(d.DocName, docName.Value)) &&
                        //      //(tag == null || d.DocDocumentTags.Any(t => EF.Functions.Like(t.Tag, tag.Value))) &&
                        //      (dateCreatedFrom == null || d.DateCreated >= Convert.ToDateTime(dateCreatedFrom.Value)) &&
                        //      (dateCreatedTo == null || d.DateCreated <= Convert.ToDateTime(dateCreatedTo.Value))
                        //  ));

                        var tagsList = "";
                        if (tag != null)
                        {
                            var tags = tag.GetValueListForLoop();
                            if (tags.Count > 1)
                            {
                                foreach (var val in tags)
                                {
                                    tagsList = tagsList + val + "~";
                                }
                            }
                        }

                        Expression<Func<CountryApplication, bool>> docsPredicate = (item) => true;
                        docsPredicate = docsPredicate.And(a =>
                          _docService.DocDocuments.Any(d =>
                              (d.DocFolder.SystemType == SystemTypeCode.Patent && d.DocFolder.DataKey == "AppId" && d.DocFolder.DataKeyValue == a.AppId) &&
                              (docName == null || EF.Functions.Like(d.DocName, docName.Value)) &&
                              (tag == null || (string.IsNullOrEmpty(tagsList) && d.DocDocumentTags.Any(t => EF.Functions.Like(t.Tag, tag.Value))) ||  (!string.IsNullOrEmpty(tagsList) && d.DocDocumentTags.Any(t => EF.Functions.Like(tagsList, '%'+ t.Tag + '%')))) &&
                              (isVerified == null || d.IsVerified==Convert.ToBoolean(isVerified.Value)) &&
                              (dateCreatedFrom == null || d.DateCreated >= Convert.ToDateTime(dateCreatedFrom.Value)) &&
                              (dateCreatedTo == null || d.DateCreated <= Convert.ToDateTime(dateCreatedTo.Value))
                          )
                        );
                        applications = applications.Where(docsPredicate);
                    }


                    mainSearchFilters.Remove(docName);
                    mainSearchFilters.Remove(tag);
                    mainSearchFilters.Remove(dateCreatedFrom);
                    mainSearchFilters.Remove(dateCreatedTo);
                    mainSearchFilters.Remove(isVerified);
                }

                if (mainSearchFilters.FirstOrDefault(f => f.Property.StartsWith("DocVerify.")) != null)
                {
                    var actionType = mainSearchFilters.FirstOrDefault(f => f.Property == "DocVerify.ActionType");
                    var verifiedBy = mainSearchFilters.FirstOrDefault(f => f.Property == "DocVerify.VerifiedBy");
                    var verifiedDateFrom = mainSearchFilters.FirstOrDefault(f => f.Property == "DocVerify.VerifiedDateFrom");
                    var verifiedDateTo = mainSearchFilters.FirstOrDefault(f => f.Property == "DocVerify.VerifiedDateTo");

                    string idType = "";
                    int idValue = 0;
                    if (actionType != null)
                    {
                        var actionTypeArray = actionType.Value.Split("|");
                        idType = actionTypeArray[0].ToString().ToLower();
                        idValue = int.Parse(actionTypeArray[1]);
                    }

                    applications = applications.Where(a => a.ActionDues.Any(ad => (verifiedBy == null || EF.Functions.Like(ad.VerifiedBy, verifiedBy.Value))
                                                        && (verifiedDateFrom == null || ad.DateVerified >= Convert.ToDateTime(verifiedDateFrom.Value))
                                                        && (verifiedDateTo == null || ad.DateVerified <= Convert.ToDateTime(verifiedDateTo.Value))));

                    if (!string.IsNullOrEmpty(idType) && idValue > 0)
                    {
                        if (settings.IsSharePointIntegrationOn && settings.IsSharePointListRealTime)
                        {
                            var graphClient = _sharePointService.GetGraphClient();
                            var docs = new List<SharePointGraphDocPicklistViewModel>();

                            if (settings.IsSharePointIntegrationByMetadataOn)
                                docs = graphClient.GetSiteDocumentNamesByMetadata(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.Patent, SharePointDocLibraryFolder.Application, "").GetAwaiter().GetResult();
                            else
                                docs = graphClient.GetSiteDocumentNames(_graphSettings.Site.RelativePath, _graphSettings.Site.HostName, SharePointDocLibrary.Patent, new List<string> { SharePointDocLibraryFolder.Application }, "").GetAwaiter().GetResult();

                            if (docs.Count > 0)
                            {
                                docs.ForEach(d =>
                                {
                                    var caseNumber = "";
                                    var country = "";
                                    var subCase = "";

                                    if (settings.IsSharePointIntegrationByMetadataOn)
                                    {
                                        var recKeys = d.RecKey.Split(SharePointSeparator.Field);
                                        caseNumber = recKeys[0];
                                        country = recKeys[1];
                                        if (recKeys.Length > 2)
                                        {
                                            subCase = recKeys[2];
                                        }
                                    }
                                    else
                                    {
                                        var folders = d.Folder.Split("/");
                                        caseNumber = folders[1];
                                        var countrySubCase = folders[2].Split(SharePointSeparator.Field);
                                        country = countrySubCase[0];
                                        if (countrySubCase.Length > 1)
                                        {
                                            subCase = countrySubCase[1];
                                        }
                                    }

                                    var application = _applicationService.CountryApplications.Where(a => a.CaseNumber == caseNumber && a.Country == country && a.SubCase == subCase).FirstOrDefaultAsync().GetAwaiter().GetResult();
                                    if (application != null)
                                        d.ParentId = application.AppId;
                                });
                                var docIds = docs.Where(d => d.ParentId > 0).Select(d => new { DriveItemId = d.Id, AppId = d.ParentId }).ToList();
                                var verifications = _docService.DocVerifications.Where(dv => docIds.Any(d => d.DriveItemId == dv.DocDocument.DocFile.DriveItemId)
                                                                && ((idType == "actid" && dv.ActId == idValue) || (idType == "actiontypeid" && dv.ActionTypeID == idValue))
                                                            )
                                                            .Select(d => d.DocDocument.DocFile.DriveItemId).ToListAsync().GetAwaiter().GetResult();

                                var appIds = docIds.Where(d => verifications.Contains(d.DriveItemId)).Select(d => d.AppId).ToList();

                                applications = applications.Where(a => appIds.Contains(a.AppId));
                            }
                            else
                            {
                                applications = applications.Where(a => false);
                            }
                        }
                        else
                        {
                            applications = applications.Where(a =>
                              _docService.DocDocuments.Any(d =>
                                  (d.DocFolder.SystemType == SystemTypeCode.Patent && d.DocFolder.DataKey == "AppId" && d.DocFolder.DataKeyValue == a.AppId) &&
                                  (d.DocVerifications.Any(dv => ((idType == "actid" && dv.ActId == idValue) || (idType == "actiontypeid" && dv.ActionTypeID == idValue))
                                  ))
                              ));
                        }
                    }

                    mainSearchFilters.Remove(actionType);
                    mainSearchFilters.Remove(verifiedBy);
                    mainSearchFilters.Remove(verifiedDateFrom);
                    mainSearchFilters.Remove(verifiedDateTo);
                }

                if (mainSearchFilters.Any())
                {
                    applications = QueryHelper.BuildCriteria<CountryApplication>(applications, mainSearchFilters);
                }
            }
            return applications;
        }

        public async Task<CPiDataSourceResult> CreateViewModelForGrid(DataSourceRequest request, IQueryable<CountryApplication> applications)
        {
            var model = applications.ProjectTo<CountryApplicationSearchResultViewModel>();

            if (request.Sorts != null && request.Sorts.Any())
                model = model.ApplySorting(request.Sorts);
            else
                model = model.OrderBy(app => app.CaseNumber).ThenBy(app => app.Country).ThenBy(app => app.SubCase);

            var ids = await model.Select(app => app.AppId).ToArrayAsync();

            return new CPiDataSourceResult()
            {
                Data = await model.ApplyPaging(request.Page, request.PageSize).ToListAsync(),
                Total = ids.Length,
                Ids = ids
            };
        }


        //public async Task<CountryApplicationDTO> CreateViewModelForDetailScreen(int id)
        //{
        //    var vm = await _applicationService.GetDetails(id);
        //    if (vm?.ImageFile != null)
        //    {
        //        vm.ImageFile = ImageHelper.GetImageUrlPath("Patent") + vm.ImageFile;
        //    }

        //    return vm;
        //}
        public async Task<CountryApplicationDetailViewModel> CreateViewModelForDetailScreen(int id)
        {
            var viewModel = new CountryApplicationDetailViewModel();

            viewModel.Priority = new CountryApplicationPriorityViewModel();
            var setting = await _settings.GetSetting();

            if (id > 0)
            {
                viewModel = await _applicationService.CountryApplications.ProjectTo<CountryApplicationDetailViewModel>()
                    .SingleOrDefaultAsync(ca => ca.AppId == id);

                if (viewModel == null)
                    return viewModel;


                viewModel.LabelTaxSchedule = (await _applicationService.GetTaxScheduleLabel(viewModel.Country, viewModel.CaseType)) ?? "Tax Schedule";

                var showTaxSheduleAndClaim = setting.CountriesWithTaxSchedAndClaimField.Contains(viewModel.Country);
                viewModel.ShowClaimField = showTaxSheduleAndClaim || viewModel.LabelTaxSchedule.ToLower().StartsWith("claim");
                viewModel.ShowTaxScheduleField = showTaxSheduleAndClaim || !viewModel.LabelTaxSchedule.ToLower().StartsWith("claim");

                viewModel.ShowNationalField = setting.CountriesWithNationalField.Contains(viewModel.Country);
                viewModel.ShowConfirmationField = setting.CountriesWithConfirmationField.Contains(viewModel.Country);

                if (setting.IsTerminalDisclaimerOn)
                {
                    viewModel.TerminalDisclaimerAppId = await _applicationService.GetActiveTerminalDisclaimerAppId(id);
                }

            }
            viewModel.ShowBillingNumberField = setting.IsBillingNoOn;
            viewModel.IsOwnerRequired = _applicationService.IsOwnerRequired;
            viewModel.IsInventorRequired = _applicationService.IsInventorRequired;

            return viewModel;
        }

        public async Task<List<InventionCountryApplicationViewModel>> GetInventionCountryApplications(int invId)
        {
            var setting = await _settings.GetSetting();
            if (setting.IsFamilyNumberOn)
            {
                var familyNumber = (await _inventionService.GetByIdAsync(invId))?.FamilyNumber;
                return await _applicationService.CountryApplications
                       .Where(c => c.InvId == invId || (!string.IsNullOrEmpty(familyNumber) && c.Invention.FamilyNumber == familyNumber))
                       //  .OrderBy(c => c.CaseNumber).ThenBy(c => c.Country).ThenBy(c => c.SubCase)
                       .ProjectTo<InventionCountryApplicationViewModel>().ToListAsync();
            }
            else
            {
                return await _applicationService.CountryApplications
                       .Where(c => c.InvId == invId)
                       //.OrderBy(c => c.CaseNumber).ThenBy(c => c.Country).ThenBy(c => c.SubCase)
                       .ProjectTo<InventionCountryApplicationViewModel>().ToListAsync();
            }
        }

        public async Task<List<PatIDSMassCopyFamilyDTO>> GetRelatedApplications(int invId, int appId, string relatedBy, bool activeOnly)
        {
            switch (relatedBy)
            {
                case RelatedBy.CaseNumber:
                    return await _applicationService.CountryApplications
                       .Where(c => c.InvId == invId && c.AppId != appId && ((activeOnly && c.PatApplicationStatus.ActiveSwitch == activeOnly) || !activeOnly)).OrderBy(c => c.CaseNumber).ThenBy(c => c.Country).ThenBy(c => c.SubCase)
                       .ProjectTo<PatIDSMassCopyFamilyDTO>().ToListAsync();

                case RelatedBy.FamilyNumber:
                    var familyNumber = (await _inventionService.GetByIdAsync(invId))?.FamilyNumber;
                    return await _applicationService.CountryApplications
                           .Where(c => c.AppId != appId && ((activeOnly && c.PatApplicationStatus.ActiveSwitch == activeOnly) || !activeOnly) && (c.InvId == invId || (!string.IsNullOrEmpty(familyNumber) && c.Invention.FamilyNumber == familyNumber)))
                           .OrderBy(c => c.CaseNumber).ThenBy(c => c.Country).ThenBy(c => c.SubCase)
                           .ProjectTo<PatIDSMassCopyFamilyDTO>().ToListAsync();

                case RelatedBy.Keyword:
                    return await _applicationService.CountryApplications
                           .Where(c => c.AppId != appId && ((activeOnly && c.PatApplicationStatus.ActiveSwitch == activeOnly) || !activeOnly) && c.Invention.Keywords.Any(rkwd => _repository.PatKeywords.Any(kwd => kwd.InvId == invId && kwd.Keyword == rkwd.Keyword)))
                           .OrderBy(c => c.CaseNumber).ThenBy(c => c.Country).ThenBy(c => c.SubCase)
                           .ProjectTo<PatIDSMassCopyFamilyDTO>().ToListAsync();

                case RelatedBy.RelatedCase:
                    return await _applicationService.CountryApplications
                           .Where(c => c.AppId != appId && ((activeOnly && c.PatApplicationStatus.ActiveSwitch == activeOnly) || !activeOnly) && _repository.PatRelatedCases.Any(rc => rc.AppId == appId && rc.RelatedAppId == c.AppId))
                           .OrderBy(c => c.CaseNumber).ThenBy(c => c.Country).ThenBy(c => c.SubCase)
                           .ProjectTo<PatIDSMassCopyFamilyDTO>().ToListAsync();
            }
            return null;
        }

        public IQueryable<CountryApplication> GetFamilyReferenceList()
        {
            return _applicationService.CountryApplications;
        }

        public IQueryable<CaseNumberLookupViewModel> GetCaseNumbersList(IQueryable<CountryApplication> countryApplications, DataSourceRequest request, string textProperty, string text, FilterType filterType)
        {
            if (request.Filters?.Count > 0)
            {
                text = ((FilterDescriptor)request.Filters[0]).Value as string;
            }

            countryApplications = QueryHelper.BuildCriteria(countryApplications, textProperty, text, filterType);
            var result = countryApplications.Select(a => new CaseNumberLookupViewModel { Id = a.AppId, CaseNumber = a.CaseNumber }).OrderBy(a => a.CaseNumber);
            return result;
        }

        public async Task<CaseNumberLookupViewModel> CaseNumberSearchValueMapper(IQueryable<CountryApplication> countryApplications, string value)
        {
            var result = await countryApplications.Where(i => i.CaseNumber == value)
                .Select(a => new CaseNumberLookupViewModel { Id = a.InvId, CaseNumber = a.CaseNumber }).FirstOrDefaultAsync();
            return result;
        }

        #region Patent Score
        public async Task<double> GetPatentScore(int appId)
        {
            var average = await _repository.PatAverageScoreDTO.FirstOrDefaultAsync(av => av.AppId == appId);
            if (average != null)
                return average.AverageScore;
            return 0;
        }
        public async Task<List<PatScoreDTO>> GetPatentScores(int appId)
        {
            var result = await _repository.PatScoreDTO.Where(s => s.AppId == appId).ToListAsync();
            return result;
        }

        //public async Task<List<PatScore>> GetPatentScores(int appId)
        //{
        //    var result = await _repository.PatScores.Where(s => s.AppId == appId).Include(c=> c.ScoreCategory).ToListAsync();
        //    return result;
        //}

        public async Task<List<PatScoreCategory>> GetPatentScoreCategories()
        {
            return await _repository.PatScoreCategories.OrderBy(c => c.Category).ToListAsync();
        }
        #endregion


        #region Family Tree View
        public async Task<FamilyTreeDiagramDTO> GetFamilyTreeDiagram(string paramType, string paramValue)
        {
            var inventions = _inventionService.QueryableList.ProjectTo<InventionDetailViewModel>();
            var applications = _applicationService.CountryApplications.ProjectTo<CountryApplicationDetailViewModel>();
            FamilyTreeDiagramDTO tree = new FamilyTreeDiagramDTO();
            if (paramType == "F")
            {
                tree.Text = paramValue;
                tree.Type = "F";
                tree.Client = "";
                tree.Title = "";
                GetFamilyTreeDiagramFamilyChildren(tree, inventions, applications);
            }
            else if (paramType == "I")
            {
                int invId;
                InventionDetailViewModel? invention = null;
                if (int.TryParse(paramValue, out invId))
                {
                    invention = inventions.FirstOrDefault(c => c.InvId == invId);
                }
                if (invention == null)
                    invention = inventions.First(c => c.CaseNumber == paramValue);
                if (!string.IsNullOrEmpty(invention.FamilyNumber))
                {
                    tree.Text = invention.FamilyNumber;
                    tree.Type = "F";
                    tree.Client = "";
                    tree.Title = "";
                    GetFamilyTreeDiagramFamilyChildren(tree, inventions, applications);
                }
                else
                {
                    tree.Text = invention.CaseNumber + "/" + invention.DisclosureStatus;
                    tree.Type = "I";
                    tree.Client = invention.ClientName ?? "";
                    tree.Title = invention.InvTitle ?? "";
                    tree.Id = invention.InvId;
                    GetFamilyTreeDiagramInventionChildren(tree, applications, invention.CaseNumber);
                }
            }
            else if (paramType == "C")
            {
                var application = applications.First(c => c.AppId == int.Parse(paramValue));
                var invention = inventions.First(c => c.CaseNumber == application.CaseNumber);
                if (!string.IsNullOrEmpty(invention.FamilyNumber))
                {
                    tree.Text = invention.FamilyNumber;
                    tree.Type = "F";
                    tree.Client = "";
                    tree.Title = "";
                    GetFamilyTreeDiagramFamilyChildren(tree, inventions, applications);
                }
                else
                {
                    tree.Text = invention.CaseNumber + "/" + invention.DisclosureStatus;
                    tree.Type = "I";
                    tree.Client = invention.ClientName ?? "";
                    tree.Title = invention.InvTitle ?? "";
                    tree.Id = invention.InvId;
                    GetFamilyTreeDiagramInventionChildren(tree, applications, invention.CaseNumber);
                }
            }

            return tree;
        }

        private void GetFamilyTreeDiagramFamilyChildren(FamilyTreeDiagramDTO family, IQueryable<InventionDetailViewModel> invs, IQueryable<CountryApplicationDetailViewModel> apps)
        {
            var inventions = invs.Where(c => c.FamilyNumber == family.Text);
            foreach (var i in inventions)
            {
                FamilyTreeDiagramDTO tree = new FamilyTreeDiagramDTO();
                tree.Text = i.CaseNumber + "/" + i.DisclosureStatus;
                tree.Type = "I";
                tree.Client = i.ClientName ?? "";
                tree.Title = i.InvTitle ?? "";
                tree.Id = i.InvId;
                GetFamilyTreeDiagramInventionChildren(tree, apps, i.CaseNumber);
                if (family.Children == null)
                {
                    family.Children = new List<FamilyTreeDiagramDTO>();
                }
                family.Children.Add(tree);
            }
        }

        private void GetFamilyTreeDiagramInventionChildren(FamilyTreeDiagramDTO invention, IQueryable<CountryApplicationDetailViewModel> apps, string caseNumber)
        {
            var applications = apps.Where(c => c.CaseNumber == caseNumber && (c.ParentAppId == null || c.ParentAppId == 0));
            foreach (var ca in applications)
            {
                FamilyTreeDiagramDTO tree = new FamilyTreeDiagramDTO();
                tree.Text = ca.CaseNumber + "/" + ca.Country + (string.IsNullOrEmpty(ca.SubCase) ? "" : "-" + ca.SubCase) + "/" + ca.CaseType + "/" + ca.ApplicationStatus;
                tree.Type = "C";
                tree.Client = ca.ClientName ?? "";
                tree.Title = ca.AppTitle ?? "";
                tree.Id = ca.AppId;
                GetFamilyTreeDiagramApplicationChildren(tree, apps, ca.AppId, 0);
                if (invention.Children == null)
                {
                    invention.Children = new List<FamilyTreeDiagramDTO>();
                }
                invention.Children.Add(tree);
            }
        }

        private void GetFamilyTreeDiagramApplicationChildren(FamilyTreeDiagramDTO countryApplication, IQueryable<CountryApplicationDetailViewModel> apps, int AppId, int index)
        {
            if (index >= 10)
                return;
            index++; // to avoid infinite loop
            var applications = apps.Where(c => c.ParentAppId != null && c.ParentAppId == AppId);
            foreach (var ca in applications)
            {
                FamilyTreeDiagramDTO tree = new FamilyTreeDiagramDTO();
                tree.Text = ca.CaseNumber + "/" + ca.Country + (string.IsNullOrEmpty(ca.SubCase) ? "" : "-" + ca.SubCase) + "/" + ca.CaseType + "/" + ca.ApplicationStatus;
                tree.Type = "C";
                tree.Client = ca.ClientName ?? "";
                tree.Title = ca.AppTitle ?? "";
                tree.Id = ca.AppId;
                GetFamilyTreeDiagramApplicationChildren(tree, apps, ca.AppId, index);
                if (countryApplication.Children == null)
                {
                    countryApplication.Children = new List<FamilyTreeDiagramDTO>();
                }
                countryApplication.Children.Add(tree);
            }
        }

        public async Task<IEnumerable<FamilyTreeDTO>> GetFamilyTree(string paramType, string paramValue, string paramParent)
        {
            return await _applicationService.GetFamilyTree(paramType, paramValue, paramParent);
        }

        public FamilyTreePatDTO GetNodeDetails(string paramType, string paramValue)
        {
            return _applicationService.GetNodeDetails(paramType, paramValue);
        }

        public void UpdateParent(int childAppId, int newParentId, string parentInfo, string userName)
        {
            _applicationService.UpdateParent(childAppId, newParentId, parentInfo, userName);
        }

        public async Task<List<SysCustomFieldSetting>> GetCustomFields()
        {
            return await _repository.SysCustomFieldSettings.Where(s => s.TableName == "tblPatCountryApplication" && s.Visible == true).OrderBy(s => s.OrderOfEntry).ToListAsync();
        }

        //public string GetExpandedNodes(string paramType, string paramValue)
        //{
        //    return _applicationService.GetExpandedNodes(paramType, paramValue);
        //}

        #endregion

        public async Task<List<WorkflowEmailViewModel>> ProcessSaveWorkflow(CountryApplication app, bool checkStatusChangeWorkFlow, string? oldApplicationStatus, string? emailUrl, string? userName, string? actionEmailUrl,
                                                        bool checkDisclosureStatusChangeWorkFlow, string? oldDisclosureStatus, string? disclosureStatusChangeEmailUrl)
        {
            var workFlows = new List<WorkflowViewModel>();
            var inventorRenEmailWorkflows = new List<WorkflowEmailViewModel>();
            var disclosureStatusChangeEmailWorkflows = new List<WorkflowEmailViewModel>();
            var dateCreated = DateTime.Now;
            var setting = await _settings.GetSetting();

            if (checkStatusChangeWorkFlow)
            {
                var workflowActions = await _workflowViewModelService.GetCountryApplicationWorkflowActions(app, PatWorkflowTriggerType.StatusChanged, false);
                if (workflowActions.Any())
                {
                    var newApplicationStatus = app.PatApplicationStatus;
                    if (newApplicationStatus.ApplicationStatus != oldApplicationStatus)
                    {
                        var newApplicationStatusId = newApplicationStatus.StatusId;
                        var workFlowActions = workflowActions.Where(a => a.Workflow.TriggerValueId == newApplicationStatusId || a.Workflow.TriggerValueId == 0).ToList();
                        workFlowActions = _workflowViewModelService.ClearPatBaseWorkflowActions(workFlowActions);

                        foreach (var item in workFlowActions)
                        {
                            workFlows.Add(new WorkflowViewModel
                            {
                                ActionTypeId = item.ActionTypeId,
                                ActionValueId = item.ActionValueId,
                                Preview = item.Preview,
                                AutoAttachImages = item.IncludeAttachments,
                                EmailUrl = emailUrl,
                                Id = app.AppId
                            });
                        }
                    }
                }
            }

            if (checkDisclosureStatusChangeWorkFlow)
            {
                var statusChangeWorkflowActions = await _workflowViewModelService.GetCountryApplicationWorkflowActions(app, PatWorkflowTriggerType.DisclosureStatusChanged, false);
                if (statusChangeWorkflowActions.Any())
                {
                    var newDisclosureStatus = await _disclosureStatusService.QueryableList.Where(st => st.DisclosureStatus == app.Invention.DisclosureStatus).FirstOrDefaultAsync();
                    var newDisclosureStatusId = newDisclosureStatus.DisclosureStatusID;
                    statusChangeWorkflowActions = statusChangeWorkflowActions.Where(a => a.Workflow.TriggerValueId == newDisclosureStatusId || a.Workflow.TriggerValueId == 0).ToList();
                    statusChangeWorkflowActions = _workflowViewModelService.ClearPatBaseWorkflowActions(statusChangeWorkflowActions);
                    if (statusChangeWorkflowActions.Any())
                    {
                        foreach (var wf in statusChangeWorkflowActions)
                        {
                            disclosureStatusChangeEmailWorkflows.Add(new WorkflowEmailViewModel
                            {
                                isAutoEmail = !wf.Preview,
                                qeSetupId = wf.ActionValueId,
                                autoAttachImages = wf.IncludeAttachments,
                                id = app.Invention.InvId,
                                fileNames = new string[] { },
                                emailUrl = disclosureStatusChangeEmailUrl,
                            });
                        }
                    }

                }
            }

            //inventor remuneration
            if (setting.IsInventorRemunerationOn)
            {
                if (app.ApplicationStatus.ToLower() == "granted" && oldApplicationStatus.ToLower() != app.ApplicationStatus.ToLower()
                    && await _applicationService.HasProducts(app.AppId))
                {

                    var workflowActions = await _workflowViewModelService.GetCountryApplicationWorkflowActions(app, PatWorkflowTriggerType.InventorRemuneration, true);
                    if (workflowActions.Any())
                    {
                        if (workflowActions.Any())
                        {
                            foreach (var wf in workflowActions)
                            {
                                inventorRenEmailWorkflows.Add(new WorkflowEmailViewModel
                                {
                                    isAutoEmail = !wf.Preview,
                                    qeSetupId = wf.ActionValueId,
                                    autoAttachImages = wf.IncludeAttachments,
                                    id = app.AppId,
                                    fileNames = new string[] { },
                                    emailUrl = emailUrl,
                                });
                            }
                        }
                    }
                }
            }

            //country law actions (new actions)
            var workflowCLActionsMain = await _workflowViewModelService.GetCountryApplicationWorkflowActions(app, PatWorkflowTriggerType.NewAction, false);
            workflowCLActionsMain = workflowCLActionsMain.Where(w => w.Workflow.TriggerValueId <= 0).ToList();
            workflowCLActionsMain = _workflowViewModelService.ClearPatBaseWorkflowActions(workflowCLActionsMain);

            List<WorkflowViewModel> workflowCLActions = workflowCLActionsMain.Select(w =>
                    new WorkflowViewModel
                    {
                        TriggerValueId = Math.Abs(w.Workflow.TriggerValueId),
                        ActionTypeId = w.ActionTypeId,
                        ActionValueId = w.ActionValueId,
                        Preview = w.Preview,
                        AutoAttachImages = w.IncludeAttachments,
                        EmailUrl = emailUrl
                    }).ToList();

            if (workflowCLActions.Any())
            {
                Expression<Func<PatCountryDue, bool>> predicate = (item) => false;
                foreach (var item in workflowCLActions)
                {
                    predicate = predicate.Or(cd => cd.CDueId == item.TriggerValueId);
                }

                var baseActionTypes = await _applicationService.PatCountryDues.Where(predicate).Select(cd => cd.ActionType).ToListAsync();
                var actionTypes = await _applicationService.PatCountryDues.Where(cd => baseActionTypes.Any(at => at == cd.ActionType)).ToListAsync();
                if (actionTypes.Any() || workflowCLActions.Any(wf => wf.TriggerValueId == 0))
                {
                    dateCreated = dateCreated.AddTicks(-(dateCreated.Ticks % TimeSpan.TicksPerSecond)); //remove the ms
                    var newCLActions = await _applicationService.QueryableChildList<PatActionDue>().Where(a => a.AppId == app.AppId && a.ComputerGenerated && a.CreatedBy == userName && a.DateCreated >= dateCreated).Include(ad => ad.CountryApplication).ToListAsync();

                    if (workflowCLActions.Any(wf => wf.TriggerValueId > 0))
                    {
                        newCLActions = newCLActions.Where(a => actionTypes.Any(at => at.ActionType == a.ActionType)).ToList();
                    }

                    //trigger is specific action
                    foreach (var item in newCLActions)
                    {
                        var actionType = actionTypes.FirstOrDefault(at => at.Country == item.Country && at.CaseType == item.CountryApplication.CaseType && at.ActionType == item.ActionType);
                        if (actionType != null)
                        {
                            var workFlowAction = workflowCLActions.FirstOrDefault(a => actionTypes.Any(at => at.ActionType == item.ActionType && at.CDueId == a.TriggerValueId));
                            if (workFlowAction.ActionValueId != 0)
                                workFlows.Add(new WorkflowViewModel
                                {
                                    ActionTypeId = workFlowAction.ActionTypeId,
                                    ActionValueId = workFlowAction.ActionValueId,
                                    Preview = workFlowAction.Preview,
                                    AutoAttachImages = workFlowAction.AutoAttachImages,
                                    EmailUrl = actionEmailUrl,
                                    Id = item.ActId
                                });
                        }
                    }

                    //trigger is all actions
                    if (workflowCLActions.Any(wf => wf.TriggerValueId == 0))
                    {
                        var workFlowAction = workflowCLActions.FirstOrDefault(wf => wf.TriggerValueId == 0);
                        if (workFlowAction.ActionValueId != 0 && !workFlows.Any(w => w.ActionTypeId == workFlowAction.ActionTypeId && w.ActionValueId == workFlowAction.ActionValueId))
                        {
                            foreach (var item in newCLActions)
                            {
                                workFlows.Add(new WorkflowViewModel
                                {
                                    ActionTypeId = workFlowAction.ActionTypeId,
                                    ActionValueId = workFlowAction.ActionValueId,
                                    Preview = workFlowAction.Preview,
                                    AutoAttachImages = workFlowAction.AutoAttachImages,
                                    EmailUrl = actionEmailUrl,
                                    Id = item.ActId
                                });
                            }

                        }
                    }
                }
            }

            var createActionWorkflows = workFlows.Where(wf => wf.ActionTypeId == (int)PatWorkflowActionType.CreateAction).Distinct().ToList();
            foreach (var item in createActionWorkflows)
            {
                await _applicationService.GenerateWorkflowAction(app.AppId, item.ActionValueId, DateTime.Now);
            }

            var closeActionWorkflows = workFlows.Where(wf => wf.ActionTypeId == (int)PatWorkflowActionType.CloseAction).Distinct().ToList();
            foreach (var item in closeActionWorkflows)
            {
                await _applicationService.CloseWorkflowAction(app.AppId, item.ActionValueId);
            }

            var emailWorkflows = workFlows.Where(wf => wf.ActionTypeId == (int)PatWorkflowActionType.SendEmail)
                 .Select(wf => new WorkflowEmailViewModel
                 {
                     isAutoEmail = !wf.Preview,
                     qeSetupId = wf.ActionValueId,
                     autoAttachImages = wf.AutoAttachImages,
                     id = (int)wf.Id,
                     fileNames = new string[] { },
                     emailUrl = wf.EmailUrl
                 }).Distinct().ToList();

            if (inventorRenEmailWorkflows.Any())
                emailWorkflows.AddRange(inventorRenEmailWorkflows);
            if (disclosureStatusChangeEmailWorkflows.Any())
                emailWorkflows.AddRange(disclosureStatusChangeEmailWorkflows);

            return emailWorkflows;

        }

        private static class RelatedBy
        {
            public const string CaseNumber = "C";
            public const string FamilyNumber = "F";
            public const string Keyword = "K";
            public const string RelatedCase = "R";
        }

    }
}
