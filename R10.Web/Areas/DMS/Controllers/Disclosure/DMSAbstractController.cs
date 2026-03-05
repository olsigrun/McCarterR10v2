using AutoMapper;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using R9.Core.Entities.DMS;
using R9.Core.Helpers;
using R9.Core.Interfaces.DMS;
using R9.Web.Areas.DMS.ViewModels;
using R9.Web.Extensions;
using R9.Web.Extensions.ActionResults;
using R9.Web.Interfaces;
using R9.Web.Security;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R9.Web.Areas.DMS.Controllers
{
    [Area("DMS"), Authorize(Policy = DMSAuthorizationPolicy.CanAccessSystem)]
    public class DMSAbstractController : BaseController
    {

        private readonly IDMSAbstractViewModelService _viewModelService;
        private readonly IDMSAbstractRepository _repository;
        private readonly IMapper _mapper;

        public DMSAbstractController(IDMSAbstractViewModelService viewModelService,
                                     IDMSAbstractRepository repository, IMapper mapper)
        {
            _viewModelService = viewModelService;
            _repository = repository;
            _mapper = mapper;
        }

        public async Task<IActionResult> AbstractRead([DataSourceRequest] DataSourceRequest request, int dmsId)
        {
            var result = (await _viewModelService.GetDisclosureAbstracts(dmsId)).ToDataSourceResult(request);
            return Json(result);
        }

        [Authorize(Policy = DMSAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> AbstractDelete([DataSourceRequest] DataSourceRequest request, [Bind(Prefix = "deleted")] DisclosureAbstractViewModel deletedDisclosureAbstract)
        {
            if (!ModelState.IsValid)
                return new JsonBadRequest(new { errors = ModelState.Errors() });

            var deletedAbstract = _mapper.Map<DMSAbstract>(deletedDisclosureAbstract);
            if (deletedAbstract.AbstractId > 0)
            {
                UpdateEntityStamps(deletedAbstract, deletedAbstract.AbstractId); //for stamping of the header record
                await _repository.DeleteAsync(deletedAbstract);
            }

            return Ok();
        }


        [Authorize(Policy = DMSAuthorizationPolicy.FullModify)]
        public async Task<IActionResult> AbstractsUpdate([DataSourceRequest] DataSourceRequest request, int dmsId, [Bind(Prefix = "updated")]IEnumerable<DisclosureAbstractViewModel> updatedDisclosureAbstract,
            [Bind(Prefix = "new")]IEnumerable<DisclosureAbstractViewModel> newDisclosureAbstract, [Bind(Prefix = "deleted")]IEnumerable<DisclosureAbstractViewModel> deletedDisclosureAbstract)
        {
            if (!ModelState.IsValid)
                return new JsonBadRequest(new { errors = ModelState.Errors() });

            var deletedAbstracts = new List<DMSAbstract>();
            foreach (var item in deletedDisclosureAbstract)
            {
                var disclosureAbstract = _mapper.Map<DMSAbstract>(item);
                deletedAbstracts.Add(disclosureAbstract);
            }

            var updatedAbstracts = new List<DMSAbstract>();
            foreach (var item in updatedDisclosureAbstract)
            {
                var disclosureAbstract = _mapper.Map<DMSAbstract>(item);
                disclosureAbstract.Language = item.AbstractLanguage.LanguageName;
                UpdateEntityStamps(disclosureAbstract, disclosureAbstract.AbstractId);
                updatedAbstracts.Add(disclosureAbstract);
            }

            var maxOrderOfEntry = await GetMaxOrderOfEntry(dmsId);
            var newAbstracts = new List<DMSAbstract>();
            foreach (var item in newDisclosureAbstract)
            {
                var disclosureAbstract = _mapper.Map<DMSAbstract>(item);
                disclosureAbstract.DMSId = dmsId;
                disclosureAbstract.OrderOfEntry = maxOrderOfEntry += 1;
                disclosureAbstract.Language = item.AbstractLanguage.LanguageName;
                UpdateEntityStamps(disclosureAbstract, disclosureAbstract.AbstractId);
                newAbstracts.Add(disclosureAbstract);
            }

            if (deletedAbstracts.Any() || updatedAbstracts.Any() || newAbstracts.Any())
                await _repository.AbstractUpdate(dmsId, User.GetUserName(), updatedAbstracts, newAbstracts, deletedAbstracts);

            return Ok();
        }

        private async Task<int> GetMaxOrderOfEntry(int dmsId)
        {
            var abstracts = await _viewModelService.GetDisclosureAbstracts(dmsId);

            if (abstracts.Count == 0)
                return 0;

            var maxOrderOfEntry = abstracts.Max(i => i.OrderOfEntry);
            return maxOrderOfEntry;
        }

    }
}