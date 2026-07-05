import { useEffect, useState, useCallback } from "react";
import { toast } from "react-toastify";
import NewsServices from "../../../services/NewsService";
import BlogTable from "./components/BlogTable";
import SearchBlogTable from "./components/SearchBlogTable";
import CreateOrEditBlog from "./modal/CreateOrEditBlog";
import DetailBlog from "./modal/DetailBlog";
import type { BlogData, BlogResponse, BlogParams } from "./types";
import type { ApiResponse } from "../../../types/responseAxios";

interface SearchParams {
  SearchTitle?: string;
  Status?: number;
  PageNumber?: number;
  PageSize?: number;
}

interface SearchValue {
  searchTitle?: string;
  status?: number;
}

interface PaginationChangeParams {
  current?: number;
  pageSize?: number;
}

const DEFAULT_PARAMS: SearchParams = {
  PageNumber: 1,
  PageSize: 6,
};

const ManageBlog = () => {
  const [blogList, setBlogList] = useState<BlogData[]>([]);
  const [totalData, setTotalData] = useState<number>(0);
  const [loading, setLoading] = useState<boolean>(false);
  const [searchParams, setSearchParams] = useState<SearchParams>(DEFAULT_PARAMS);
  const [createBlogOpen, setCreateBlogOpen] = useState<boolean>(false);
  const [selectedBlogForEdit, setSelectedBlogForEdit] = useState<BlogData | undefined>(undefined);
  const [detailBlogOpen, setDetailBlogOpen] = useState<boolean>(false);
  const [selectedBlogForDetail, setSelectedBlogForDetail] = useState<BlogData | null>(null);
  const fetchBlogList = useCallback(async (): Promise<void> => {
    try {
      setLoading(true);
      const params: BlogParams = {
        PageNumber: searchParams.PageNumber ?? 1,
        PageSize: searchParams.PageSize ?? 6,
        SearchTitle: searchParams.SearchTitle,
        Status: searchParams.Status,
      };

      // Remove undefined values
      Object.keys(params).forEach((key) => {
        if (params[key as keyof BlogParams] === undefined) {
          delete params[key as keyof BlogParams];
        }
      });

      const response: ApiResponse<BlogResponse> = await NewsServices.getListNews(params);

      if (response.code === 200 && response.data) {
        const data = response.data;
        setTotalData(data.totalCount || 0);
        setBlogList(data.blogs || []);
      } else {
        toast.error(response.message || "Không thể tải danh sách bài viết!");
        setBlogList([]);
        setTotalData(0);
      }
    } catch (error) {
      console.error("Error fetching blog list:", error);
      toast.error("Lỗi khi tải danh sách bài viết!");
      setBlogList([]);
      setTotalData(0);
    } finally {
      setLoading(false);
    }
  }, [searchParams]);

  useEffect(() => {
    fetchBlogList();
  }, [fetchBlogList]);

  const onSearch = (searchValue: SearchValue): void => {
    const newParams: SearchParams = {
      ...searchParams,
      PageNumber: 1,
    };

    if (searchValue.searchTitle) {
      newParams.SearchTitle = searchValue.searchTitle;
    } else {
      delete newParams.SearchTitle;
    }

    if (searchValue.status !== undefined) {
      newParams.Status = searchValue.status;
    } else {
      delete newParams.Status;
    }

    setSearchParams(newParams);
  };

  const onChangeTable = (pagination: PaginationChangeParams): void => {
    const newParams: SearchParams = {
      ...searchParams,
      PageNumber: pagination.current || 1,
      PageSize: pagination.pageSize || 8,
    };

    setSearchParams(newParams);
  };
  const handleView = (record: BlogData): void => {
    setSelectedBlogForDetail(record);
    setDetailBlogOpen(true);
  };

  const handleEdit = (record: BlogData): void => {
    setSelectedBlogForEdit(record);
    setCreateBlogOpen(true);
  };

  const handleAddNew = (): void => {
    setSelectedBlogForEdit(undefined);
    setCreateBlogOpen(true);
  };
  const handleModalClose = (): void => {
    setCreateBlogOpen(false);
    setSelectedBlogForEdit(undefined);
  };

  const handleDetailModalClose = (): void => {
    setDetailBlogOpen(false);
    setSelectedBlogForDetail(null);
  };

  const handleDetailModalEdit = (blog: BlogData): void => {
    setSelectedBlogForEdit(blog);
    setCreateBlogOpen(true);
    setDetailBlogOpen(false);
    setSelectedBlogForDetail(null);
  };

  const handleCreateBlogSuccess = (): void => {
    fetchBlogList();
    handleModalClose();
  };

  return (
    <section className="w-full h-full p-6 bg-gray-50 min-h-screen">
      <div className="max-w-7xl mx-auto">
        {/* Main Content */}
        <div className="w-full" id="blog-table-list">
          <BlogTable
            blogData={blogList}
            headerTable={<SearchBlogTable onSearch={onSearch} onAddNew={handleAddNew} />}
            onChange={onChangeTable}
            total={totalData}
            loading={loading}
            pageSize={searchParams.PageSize}
            currentPage={searchParams.PageNumber}
            onEdit={handleEdit}
            onRowClick={handleView}
            onStatusChange={fetchBlogList}
          />
        </div>
      </div>

      {/* Create/Edit Blog Modal */}
      <CreateOrEditBlog
        open={createBlogOpen}
        onCancel={handleModalClose}
        onSuccess={handleCreateBlogSuccess}
        blogData={selectedBlogForEdit}
      />

      {/* Detail Blog Modal */}
      <DetailBlog
        open={detailBlogOpen}
        onCancel={handleDetailModalClose}
        blogData={selectedBlogForDetail}
        onEdit={handleDetailModalEdit}
      />
    </section>
  );
};

export default ManageBlog;
