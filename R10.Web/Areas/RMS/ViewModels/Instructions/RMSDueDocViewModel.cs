using R10.Core.Entities.RMS;

namespace R10.Web.Areas.RMS.ViewModels
{
    public class RMSDueDocViewModel : RMSDueDocDetail
    {
        public string? DocName { get; set; }
        public string? DocDescription { get; set; }
    }
}
