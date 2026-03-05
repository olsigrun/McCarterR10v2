using R10.Web.Areas.Shared.ViewModels;
using System.Collections.Generic;
using System.Threading.Tasks;

namespace R10.Web.Interfaces
{
    public interface IPacImageViewModelService : IImageViewModelService
    {
        Task<List<DocDocumentListViewModel>> CreateViewModelForDownload(int parentId, string selection);
    }
}
