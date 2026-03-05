using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using R10.Core.Entities.Patent;

namespace R10.Infrastructure.Data.Patent.mappings
{
    public class PatEPODocumentMapGuideMap : IEntityTypeConfiguration<PatEPODocumentMapGuide>
    {
        public void Configure(EntityTypeBuilder<PatEPODocumentMapGuide> builder)
        {
            builder.ToTable("tblPatEPODocumentMapGuide");
            builder.HasKey(d => new { d.GuideId });
            builder.HasIndex(d => new { d.MapId, d.GuideFileName }).IsUnique();
            builder.HasOne(d => d.Map).WithMany(d => d.MapGuides).HasPrincipalKey(d => d.MapId).HasForeignKey(d => d.MapId);
        }
    }
}
