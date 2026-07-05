import {
  Table,
  Button,
  Space,
  Image,
  Tooltip,
  Popconfirm,
  message,
  type PopconfirmProps,
} from "antd";
import {
  EditOutlined,
  DeleteOutlined,
  ArrowUpOutlined,
  EyeInvisibleOutlined,
} from "@ant-design/icons";
import type { ColumnsType } from "antd/es/table";
import type { BlogData } from "../types";
import { getBlogStatusTag } from "../utils";
import NewsServices from "../../../../services/NewsService";
import type { ApiResponse } from "../../../../types/responseAxios";

interface BlogTableProps {
  blogData: BlogData[];
  headerTable: React.ReactNode;
  onChange: (pagination: { current?: number; pageSize?: number }) => void;
  total: number;
  loading: boolean;
  pageSize?: number;
  currentPage?: number;
  onEdit?: (record: BlogData) => void;
  onRowClick?: (record: BlogData) => void;
  onStatusChange?: () => void;
}

const BlogTable = ({
  blogData,
  headerTable,
  onChange,
  total,
  loading,
  pageSize = 8,
  currentPage = 1,
  onEdit,
  onRowClick,
  onStatusChange,
}: BlogTableProps) => {
  const formatDate = (dateString: string) => {
    return new Date(dateString).toLocaleDateString("vi-VN", {
      year: "numeric",
      month: "2-digit",
      day: "2-digit",
      hour: "2-digit",
      minute: "2-digit",
    });
  };
  const truncateText = (text: string, maxLength: number = 100) => {
    return text.length > maxLength
      ? text.substring(0, maxLength) + "..."
      : text;
  };
  // Handle submit for approval (status = 2)
  const handleSubmitForApproval = async (record: BlogData) => {
    try {
      const response: ApiResponse<unknown> =
        await NewsServices.changeStatusBlog({
          BlogId: record.blogId,
          Status: 1,
          Note: "",
        });

      if (response.code === 200) {
        message.success("Gửi duyệt bài viết thành công!");
        onStatusChange?.();
      } else {
        message.error(response.message || "Lỗi khi gửi duyệt bài viết!");
      }
    } catch (error) {
      console.error("Error submitting blog for approval:", error);
      message.error("Lỗi khi gửi duyệt bài viết!");
    }
  };

  // Handle hide (status = 3)
  const handleHideBlog = async (record: BlogData) => {
    try {
      const response: ApiResponse<unknown> =
        await NewsServices.changeStatusBlog({
          BlogId: record.blogId,
          Status: 3,
          Note: "",
        });

      if (response.code === 200) {
        message.success("Xóa bài viết thành công!");
        onStatusChange?.(); // Refresh the list
      } else {
        message.error(response.message || "Lỗi khi xóa bài viết!");
      }
    } catch (error) {
      console.error("Error deleting blog:", error);
      message.error("Lỗi khi xóa bài viết!");
    }
  };

  // Handle delete draft (status = 0)
  const handleDeleteBlog = async (record: BlogData) => {
    try {
      const response: ApiResponse<unknown> = await NewsServices.deleteBlog({
        BlogId: record.blogId,
      });

      if (response.code === 200) {
        message.success("Xóa bài viết thành công!");
        onStatusChange?.(); // Refresh the list
      } else {
        message.error(response.message || "Lỗi khi xóa bài viết!");
      }
    } catch (error) {
      console.error("Error deleting blog:", error);
      message.error("Lỗi khi xóa bài viết!");
    }
  };

  const cancel: PopconfirmProps["onCancel"] = () => {
    console.log("Operation cancelled");
  };

  const columns: ColumnsType<BlogData> = [
    {
      title: "STT",
      key: "index",
      width: 60,
      align: "center",
      render: (_: unknown, __: BlogData, index: number) => {
        return (currentPage - 1) * pageSize + index + 1;
      },
    },
    {
      title: "Hình ảnh",
      dataIndex: "thumbnailUrl",
      key: "thumbnailUrl",
      width: 100,
      align: "center",
      render: (thumbnailUrl: string, record: BlogData) => (
        <Image
          src={thumbnailUrl}
          alt={record.title}
          width={60}
          height={40}
          className="rounded-lg object-cover"
          fallback="data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAMIAAADDCAYAAADQvc6UAAABRWlDQ1BJQ0MgUHJvZmlsZQAAKJFjYGASSSwoyGFhYGDIzSspCnJ3UoiIjFJgf8LAwSDCIMogwMCcmFxc4BgQ4ANUwgCjUcG3awyMIPqyLsis7PPOq3QdDFcvjV3jOD1boQVTPQrgSkktTgbSf4A4LbmgqISBgTEFyFYuLykAsTuAbJEioKOA7DkgdjqEvQHEToKwj4DVhAQ5A9k3gGyB5IxEoBmML4BsnSQk8XQkNtReEOBxcfXxUQg1Mjc0dyHgXNJBSWpFCYh2zi+oLMpMzyhRcASGUqqCZ16yno6CkYGRAQMDKMwhqj/fAIcloxgHQqxAjIHBEugw5sUIsSQpBobtQPdLciLEVJYzMPBHMDBsayhILEqEO4DxG0txmrERhM29nYGBddr//5/DGRjYNRkY/l7////39v///y4Dmn+LgeHANwDrkl1AuO+pmgAAADhlWElmTU0AKgAAAAgAAYdpAAQAAAABAAAAGgAAAAAAAqACAAQAAAABAAAAwqADAAQAAAABAAAAwwAAAAD9b/HnAAAHlklEQVR4Ae3dP3Ik1RnG4W+FgYxN"
          preview={false}
        />
      ),
    },
    {
      title: "Tiêu đề",
      dataIndex: "title",
      key: "title",
      width: 200,
      render: (title: string) => (
        <Tooltip title={title}>
          <div className="font-medium text-gray-800">
            {truncateText(title, 50)}
          </div>
        </Tooltip>
      ),
    },
    {
      title: "Nội dung",
      dataIndex: "content",
      key: "content",
      width: 400,
      render: (content: string) => (
        <Tooltip title={content}>
          <div className="text-gray-600">{truncateText(content, 80)}</div>
        </Tooltip>
      ),
    },
    {
      title: "Trạng thái",
      dataIndex: "status",
      key: "status",
      width: 120,
      align: "center",
      render: (status: number) => getBlogStatusTag(status),
    },
    {
      title: "Ngày tạo",
      dataIndex: "createdAt",
      key: "createdAt",
      width: 150,
      render: (createdAt: string) => (
        <div className="text-sm text-gray-600">{formatDate(createdAt)}</div>
      ),
    },
    {
      title: "Ngày cập nhật",
      dataIndex: "updatedAt",
      key: "updatedAt",
      width: 150,
      render: (updatedAt: string) => (
        <div className="text-sm text-gray-600">
          {updatedAt && updatedAt !== "0001-01-01T00:00:00"
            ? formatDate(updatedAt)
            : "Chưa cập nhật"}
        </div>
      ),
    },
    {
      title: "Ghi chú",
      dataIndex: "note",
      key: "note",
      width: 150,
      render: (note: string) => (
        <div className="text-sm text-gray-600">
          {note ? truncateText(note, 50) : "Không có ghi chú"}
        </div>
      ),
    },
    {
      title: "Thao tác",
      key: "action",
      width: 150,
      align: "center",
      fixed: "right",
      render: (_: unknown, record: BlogData) => (
        <Space size="small" onClick={(e) => e.stopPropagation()}>
          {(record.status === 0 || record.status === 5) && (
            <Tooltip title="Gửi duyệt">
              <Popconfirm
                title="Xác nhận gửi duyệt"
                description={`Bạn có chắc chắn muốn gửi duyệt bài viết "${record.title}"?`}
                onConfirm={() => handleSubmitForApproval(record)}
                onCancel={cancel}
                okText="Xác nhận"
                cancelText="Hủy"
              >
                <Button
                  type="text"
                  icon={<ArrowUpOutlined />}
                  className="!text-blue-600 !hover:bg-blue-50"
                />
              </Popconfirm>
            </Tooltip>
          )}
          {(record.status === 0 || record.status === 5) && (
            <Tooltip title="Chỉnh sửa">
              <Button
                type="text"
                icon={<EditOutlined />}
                onClick={(e) => {
                  e.stopPropagation();
                  onEdit?.(record);
                }}
                className="!text-green-600 !hover:bg-green-50"
              />
            </Tooltip>
          )}
          {record.status === 2 && (
            <Tooltip title="Ẩn bài viết">
              <Popconfirm
                title="Xác nhận ẩn bài viết"
                description={`Bạn có chắc chắn muốn ẩn bài viết "${record.title}"?`}
                onConfirm={() => handleHideBlog(record)}
                onCancel={cancel}
                okText="Xác nhận"
                cancelText="Hủy"
              >
                <Button
                  type="text"
                  icon={<EyeInvisibleOutlined />}
                  className="!text-gray-600 !hover:bg-red-50"
                />
              </Popconfirm>
            </Tooltip>
          )}
          {record.status === 0 && (
            <Tooltip title="Xóa bản nháp">
              <Popconfirm
                title="Xác nhận xóa bản nháp"
                description={`Bạn có chắc chắn muốn xóa bản nháp "${record.title}"?`}
                onConfirm={() => handleDeleteBlog(record)}
                onCancel={cancel}
                okText="Xác nhận"
                cancelText="Hủy"
              >
                <Button
                  type="text"
                  icon={<DeleteOutlined />}
                  className="!text-red-600 !hover:bg-red-50"
                />
              </Popconfirm>
            </Tooltip>
          )}
        </Space>
      ),
    },
  ];

  return (
    <div className="w-full">
      {headerTable}
      <div className="bg-white rounded-lg shadow-sm border border-gray-200">
        <Table
          columns={columns}
          dataSource={blogData}
          rowKey="blogId"
          loading={loading}
          scroll={{ x: 1200 }}
          pagination={{
            current: currentPage,
            pageSize: pageSize,
            total: total,
            showSizeChanger: true,
            showQuickJumper: true,
            showTotal: (total, range) =>
              `${range[0]}-${range[1]} của ${total} bài viết`,
            pageSizeOptions: ["6", "12", "24", "32"],
          }}
          onChange={onChange}
          className="ant-table-custom"
          onRow={(record) => ({
            onClick: () => onRowClick?.(record),
            style: { cursor: "pointer" },
          })}
        />
      </div>

      <style>{`
        .ant-table-custom .ant-table-thead > tr > th {
          background: #f8fafc;
          font-weight: 600;
          color: #374151;
          border-bottom: 2px solid #e5e7eb;
        }
          .ant-table-custom .ant-table-tbody > tr:hover > td {
          background: #e0f2fe !important;
          transition: background-color 0.2s ease;
        }
        
        .ant-table-custom .ant-table-tbody > tr {
          cursor: pointer;
          transition: all 0.2s ease;
        }
        
        .ant-table-custom .ant-table-tbody > tr:hover {
          box-shadow: 0 2px 8px rgba(0, 0, 0, 0.1);
          transform: translateY(-1px);
        }
        
        .ant-table-custom .ant-table-tbody > tr > td {
          border-bottom: 1px solid #f1f5f9;
          padding: 12px 16px;
        }
          .ant-table-custom .ant-pagination {
          margin: 16px 0;
          text-align: center;
        }
        
        .ant-table-custom .ant-btn {
          z-index: 10;
          position: relative;
        }
        
        .ant-table-custom .ant-btn:hover {
          transform: none !important;
        }
      `}</style>
    </div>
  );
};

export default BlogTable;
