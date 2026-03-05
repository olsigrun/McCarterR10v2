
namespace R10.Web.Areas.Shared.ViewModels
{
    public class EmailSetupListViewModel
    {
        public int EmailSetupId { get; set; }
        public int EmailTypeId { get; set; }
        public string? Language { get; set; }
        public bool Default { get; set; }
        public string? Subject { get; set; }
        public string? LanguageCulture { get; set; }
    }
}
