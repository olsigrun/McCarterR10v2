using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;

namespace R10.Web.Models.PageViewModels
{
    public class PageViewModel
    {
        public PageType Page { get; set; }
        public string PageId { get; set; }
        public string Title { get; set; }
        public bool CanAddRecord { get; set; }
        public int RecordId { get; set; }
        public bool SingleRecord { get; set; }
        public bool FromSearch { get; set; }
        public string ActiveTab { get; set; }
        public int GridPageSize { get; set; } = 20;
        public DetailPagePermission PagePermission { get; set; }
        public bool HasSavedCriteria { get; set; }
        public string SystemType { get; set; }

        //testing add new record using multistep
        public string PartialViewName { get; set; }

        public string BeforeSubmit { get; set; }
        public string AfterInsert { get; set; }
        public object AfterInsertOptions { get; set; }
        public string AfterCancelledInsert { get; set; }

        public object Data { get; set; }

        public string DetailsLinkTemplate(string url, string columnName)
        {
            return $"<a href='{url}' class='details-link'>#: {columnName}#</a>";
        }

        // dont delete the function below, we might needit again in the future
        //public string DetailsLinkTemplateWithDefaultImage(string url, string columnName, string imageFileName)
        //{
        //    return $"<a href='{url}' class='details-link'><span onmouseover=\"showDefaultImage(\'{imageFileName}\')\" onmouseout=\"hideDefaultImage(\'{imageFileName}\')\">#: {columnName}#</span></a>";
        //}

        public string ExportToExcelButton(string exportToExcelLabel, bool hasExportToExcelSetup = false,string exportSetupLabel="")
        {
            var setupButton = String.Empty;
            if (hasExportToExcelSetup) {
                setupButton = $"<a class='k-button k-button-icontext k-export-settings' title='{exportSetupLabel}' href='\\#'><i class='fal fa-cog pr-2'></i>{exportSetupLabel}</a>";
            }
            var excelButton = $"<a class='k-button k-button-icontext k-grid-excel no-results-hide' href='\\#'><i class='fal fa-file-excel pr-2'></i>{exportToExcelLabel}</a>";
            return $"{excelButton}{setupButton}";
        }

        public string AddButton(string addUrl, string addLabel)
        {
            return this.CanAddRecord && !string.IsNullOrEmpty(addUrl) ? $"<a class='k-button page-nav' data-url='{addUrl}' href='\\#'><i class='fal fa-plus pr-2'></i>{addLabel}</a>" : "";
        }

        public string ClearFiltersButton(string clearFiltersLabel)
        {
            return $"<a href='\\#' title='{clearFiltersLabel}' class='search-clear k-button' style='display: none;'><i class='far fa-times pr-2'></i><span class='label'>{clearFiltersLabel}</span></a>";
        }

        public string ToolbarTemplate(string addUrl, string addLabel, string exportToExcelLabel,bool hasExportToExcelSetup=false, string exportSetupLabel="")
        {
            return $"<nav class='nav nav-left sidebar-link'>{ExportToExcelButton(exportToExcelLabel, hasExportToExcelSetup, exportSetupLabel)}{AddButton(addUrl, addLabel)}</nav>";
        }

        public string ToolbarTemplate(string addUrl, string addLabel, string exportToExcelLabel, string clearFiltersLabel)
        {
            return $"<nav class='nav nav-left sidebar-link'>{ClearFiltersButton(clearFiltersLabel)}{ExportToExcelButton(exportToExcelLabel)}{AddButton(addUrl, addLabel)}</nav>";
        }
    }

    public enum PageType
    {
        Search,
        SearchResults,
        Detail,
        DetailContent,
        CompactSearchResults,
        CompactSearchPage
    }
}
