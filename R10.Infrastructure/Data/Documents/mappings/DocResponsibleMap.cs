using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using R10.Core.Entities.Documents;


namespace R10.Infrastructure.Data.Documents.mappings
{
    public class DocResponsibleMap : IEntityTypeConfiguration<DocResponsible>
    {
        public void Configure(EntityTypeBuilder<DocResponsible> builder)
        {
            builder.ToTable("tblDocResponsible");
            builder.HasKey(d => d.RespId);
            builder.HasIndex(d => new { d.DocId, d.UserId, d.GroupId}).IsUnique();
            builder.HasOne(vd => vd.DocDocument).WithMany(vd => vd.DocResponsibles).HasForeignKey(vd => vd.DocId).HasPrincipalKey(pk => pk.DocId).IsRequired(false);
        }
    }
}
